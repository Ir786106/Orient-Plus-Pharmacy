begin;
create table public.medicines (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), sku text not null, name text not null, unit text not null default 'pack', price_minor bigint not null check(price_minor between 0 and 1000000000), requires_prescription boolean not null default true, active boolean not null default true, unique(organization_id,id), unique(organization_id,sku)
);
create table public.inventory_batches (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, branch_id uuid not null, medicine_id uuid not null, lot text not null, expiry date not null, quantity bigint not null check(quantity between 0 and 1000000000), reserved bigint not null default 0 check(reserved between 0 and quantity), unit_cost_minor bigint check(unit_cost_minor>=0), status text not null default 'available' check(status in ('available','quarantined','recalled')), created_at timestamptz not null default now(),
 foreign key(organization_id,branch_id) references public.branches(organization_id,id), foreign key(organization_id,medicine_id) references public.medicines(organization_id,id),
 unique(organization_id,branch_id,id), unique(organization_id,branch_id,medicine_id,lot,expiry)
);
create index fefo_idx on public.inventory_batches(organization_id,branch_id,medicine_id,expiry,id) where status='available';
create table public.stock_movements (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, branch_id uuid not null, batch_id uuid not null, delta bigint not null, reserved_delta bigint not null default 0, action text not null, request_id uuid not null, actor_id uuid not null references public.profiles(id), created_at timestamptz not null default now(),
 foreign key(organization_id,branch_id,batch_id) references public.inventory_batches(organization_id,branch_id,id), check(delta<>0 or reserved_delta<>0)
);
create table public.stock_reservations (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, branch_id uuid not null, medicine_id uuid not null, quantity bigint not null check(quantity>0), actor_id uuid not null references public.profiles(id), status text not null default 'active' check(status in ('active','released','consumed')), created_at timestamptz not null default now(),
 foreign key(organization_id,branch_id) references public.branches(organization_id,id), foreign key(organization_id,medicine_id) references public.medicines(organization_id,id), unique(organization_id,branch_id,id)
);
create table public.stock_reservation_items (
 organization_id uuid not null, branch_id uuid not null, reservation_id uuid not null, batch_id uuid not null, quantity bigint not null check(quantity>0), primary key(reservation_id,batch_id),
 foreign key(organization_id,branch_id,reservation_id) references public.stock_reservations(organization_id,branch_id,id), foreign key(organization_id,branch_id,batch_id) references public.inventory_batches(organization_id,branch_id,id)
);
create table app_private.requests (
 organization_id uuid not null references public.organizations(id), key uuid not null, actor_id uuid not null references public.profiles(id), operation text not null, payload jsonb not null, result uuid, primary key(organization_id,key)
);
revoke all on app_private.requests from public,anon,authenticated;
create function app_private.begin_request(p_org uuid,p_key uuid,p_operation text,p_payload jsonb) returns uuid language plpgsql security definer set search_path='' as $$
 declare r app_private.requests%rowtype;
 begin
 if p_key is null or auth.uid() is null then raise exception 'Request key and actor required'; end if;
 insert into app_private.requests(organization_id,key,actor_id,operation,payload) values(p_org,p_key,auth.uid(),p_operation,p_payload) on conflict do nothing;
 select * into r from app_private.requests where organization_id=p_org and key=p_key for update;
 if r.actor_id<>auth.uid() or r.operation<>p_operation or r.payload<>p_payload then raise exception 'Request key conflict'; end if;
 return r.result;
 end
$$;
create function app_private.finish_request(p_org uuid,p_key uuid,p_result uuid) returns void language sql security definer set search_path='' as $$
 update app_private.requests set result=p_result where organization_id=p_org and key=p_key
$$;
create function app_private.move_stock(p_org uuid,p_branch uuid,p_batch uuid,p_delta bigint,p_reserved_delta bigint,p_action text,p_key uuid) returns void language plpgsql security definer set search_path='' as $$
 begin
 update public.inventory_batches set quantity=quantity+p_delta,reserved=reserved+p_reserved_delta where organization_id=p_org and branch_id=p_branch and id=p_batch;
 if not found then raise exception 'Batch not found'; end if;
 insert into public.stock_movements(organization_id,branch_id,batch_id,delta,reserved_delta,action,request_id,actor_id) values(p_org,p_branch,p_batch,p_delta,p_reserved_delta,p_action,p_key,auth.uid());
 end
$$;
create function public.reserve_stock(p_org uuid,p_branch uuid,p_medicine uuid,p_quantity bigint,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare v_id uuid; v_left bigint:=p_quantity; v_take bigint; b record;
 begin
 perform app_private.require_permission(p_org,p_branch,'inventory.reserve');
 if p_quantity is null or p_quantity<=0 or p_quantity>1000000 then raise exception 'Invalid quantity'; end if;
 v_id:=app_private.begin_request(p_org,p_key,'reserve',jsonb_build_array(p_branch,p_medicine,p_quantity)); if v_id is not null then return v_id; end if;
 if not exists(select 1 from public.medicines m where m.organization_id=p_org and m.id=p_medicine and m.active and not m.requires_prescription) then raise exception 'Medicine unavailable or requires prescription'; end if;
 insert into public.stock_reservations(organization_id,branch_id,medicine_id,quantity,actor_id) values(p_org,p_branch,p_medicine,p_quantity,auth.uid()) returning id into v_id;
 for b in select id,quantity,reserved from public.inventory_batches where organization_id=p_org and branch_id=p_branch and medicine_id=p_medicine and status='available' and expiry>(now() at time zone 'Asia/Karachi')::date and quantity>reserved order by expiry,id for update loop
 v_take:=least(v_left,b.quantity-b.reserved);
 if v_take>0 then
 perform app_private.move_stock(p_org,p_branch,b.id,0,v_take,'reserve',p_key);
 insert into public.stock_reservation_items values(p_org,p_branch,v_id,b.id,v_take);
 v_left:=v_left-v_take; end if;
 exit when v_left=0;
 end loop;
 if v_left<>0 then raise exception 'Insufficient eligible stock'; end if;
 perform app_private.finish_request(p_org,p_key,v_id); perform app_private.log_event(p_org,p_branch,'stock.reserve',v_id,p_key); return v_id;
 end
$$;
create function public.release_stock(p_org uuid,p_branch uuid,p_reservation uuid,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare v_result uuid; r record; b record;
 begin
 perform app_private.require_permission(p_org,p_branch,'inventory.reserve');
 v_result:=app_private.begin_request(p_org,p_key,'release',jsonb_build_array(p_branch,p_reservation)); if v_result is not null then return v_result; end if;
 select * into r from public.stock_reservations where organization_id=p_org and branch_id=p_branch and id=p_reservation for update;
 if not found or r.status<>'active' then raise exception 'Reservation not active'; end if;
 for b in select batch_id,quantity from public.stock_reservation_items where reservation_id=p_reservation order by batch_id loop
 perform app_private.move_stock(p_org,p_branch,b.batch_id,0,-b.quantity,'release',p_key); end loop;
 update public.stock_reservations set status='released' where id=p_reservation;
 perform app_private.finish_request(p_org,p_key,p_reservation);perform app_private.log_event(p_org,p_branch,'stock.release',p_reservation,p_key);return p_reservation;
 end
$$;
create function public.adjust_stock(p_org uuid,p_branch uuid,p_batch uuid,p_delta bigint,p_reason text,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare v_result uuid; b record;
 begin
 perform app_private.require_permission(p_org,p_branch,'inventory.adjust');
 if p_delta is null or p_delta=0 or abs(p_delta)>1000000 or p_reason is null or length(trim(p_reason)) not between 1 and 200 then raise exception 'Invalid adjustment'; end if;
 v_result:=app_private.begin_request(p_org,p_key,'adjust',jsonb_build_array(p_branch,p_batch,p_delta,p_reason));if v_result is not null then return v_result;end if;
 select * into b from public.inventory_batches where organization_id=p_org and branch_id=p_branch and id=p_batch for update;
 if not found or (p_delta>0 and (b.status<>'available' or b.expiry<=(now() at time zone 'Asia/Karachi')::date)) then raise exception 'Batch unavailable';end if;
 perform app_private.move_stock(p_org,p_branch,p_batch,p_delta,0,'adjust',p_key);perform app_private.finish_request(p_org,p_key,p_batch);perform app_private.log_event(p_org,p_branch,'stock.adjust',p_batch,p_key);return p_batch;
 end
$$;
alter table public.medicines enable row level security;
alter table public.inventory_batches enable row level security;
alter table public.stock_movements enable row level security;
alter table public.stock_reservations enable row level security;
alter table public.stock_reservation_items enable row level security;
revoke all on public.medicines,public.inventory_batches,public.stock_movements,public.stock_reservations,public.stock_reservation_items from public,anon,authenticated;
grant select on public.medicines,public.inventory_batches,public.stock_movements,public.stock_reservations,public.stock_reservation_items to authenticated;
create policy catalog_read on public.medicines for select to authenticated using(app_private.is_member(organization_id));
create policy batch_read on public.inventory_batches for select to authenticated using(app_private.allowed(organization_id,branch_id,'inventory.read'));
create policy movement_read on public.stock_movements for select to authenticated using(app_private.allowed(organization_id,branch_id,'inventory.read'));
create policy reservation_read on public.stock_reservations for select to authenticated using(app_private.allowed(organization_id,branch_id,'inventory.read'));
create policy reservation_item_read on public.stock_reservation_items for select to authenticated using(app_private.allowed(organization_id,branch_id,'inventory.read'));
revoke all on function app_private.begin_request(uuid,uuid,text,jsonb),app_private.finish_request(uuid,uuid,uuid),app_private.move_stock(uuid,uuid,uuid,bigint,bigint,text,uuid) from public,anon,authenticated;
revoke all on function public.reserve_stock(uuid,uuid,uuid,bigint,uuid),public.release_stock(uuid,uuid,uuid,uuid),public.adjust_stock(uuid,uuid,uuid,bigint,text,uuid) from public,anon,authenticated;
grant execute on function public.reserve_stock(uuid,uuid,uuid,bigint,uuid),public.release_stock(uuid,uuid,uuid,uuid),public.adjust_stock(uuid,uuid,uuid,bigint,text,uuid) to authenticated;
commit;
