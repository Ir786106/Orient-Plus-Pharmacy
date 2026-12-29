begin;
alter table public.organizations add column retail_enabled boolean not null default false;
alter table public.branches add column retail_enabled boolean not null default false;
alter table public.medicines add column retail_enabled boolean not null default false;
create function app_private.retail_available(p_org uuid,p_branch uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.organizations o join public.branches b on b.organization_id=o.id where o.id=p_org and b.id=p_branch and o.active and o.retail_enabled and b.active and b.retail_enabled)
$$;
revoke all on function app_private.retail_available(uuid,uuid) from public,anon,authenticated;
grant execute on function app_private.retail_available(uuid,uuid) to authenticated;
create policy retail_org on public.organizations for select to authenticated using(active and retail_enabled);
create policy retail_branch on public.branches for select to authenticated using(app_private.retail_available(organization_id,id));
create policy retail_catalog on public.medicines for select to authenticated using(active and retail_enabled and exists(select 1 from public.branches b where b.organization_id=medicines.organization_id and app_private.retail_available(b.organization_id,b.id)));

create table public.customer_addresses (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id), address text not null check(length(trim(address)) between 5 and 500), created_at timestamptz not null default now(), unique(user_id,id)
);
create table public.orders (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, branch_id uuid not null, customer_id uuid not null references public.profiles(id), address_id uuid not null, status text not null check(status in ('pending_verification','confirmed','cancelled')), total_minor bigint not null check(total_minor>=0), payment_method text not null default 'cod' check(payment_method='cod'), requires_prescription boolean not null, created_at timestamptz not null default now(),
 foreign key(organization_id,branch_id) references public.branches(organization_id,id),
 foreign key(customer_id,address_id) references public.customer_addresses(user_id,id), unique(organization_id,branch_id,id)
);
create table public.order_items (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, branch_id uuid not null, order_id uuid not null, medicine_id uuid not null, quantity bigint not null check(quantity between 1 and 100), price_minor bigint not null check(price_minor>=0), requires_prescription boolean not null,
 foreign key(organization_id,branch_id,order_id) references public.orders(organization_id,branch_id,id), foreign key(organization_id,medicine_id) references public.medicines(organization_id,id), unique(order_id,medicine_id)
);
create table public.order_status_history (
 id uuid primary key default gen_random_uuid(), order_id uuid not null references public.orders(id), status text not null check(status in ('pending_verification','confirmed','cancelled')), actor_id uuid not null references public.profiles(id), created_at timestamptz not null default now()
);
alter table public.stock_reservations add column order_id uuid;
alter table public.stock_reservations add constraint reservation_order_fk foreign key(organization_id,branch_id,order_id) references public.orders(organization_id,branch_id,id);
create index order_customer_idx on public.orders(customer_id,created_at desc);
create index order_branch_idx on public.orders(organization_id,branch_id,status);
create function app_private.reserve_order_item(p_org uuid,p_branch uuid,p_order uuid,p_medicine uuid,p_quantity bigint,p_key uuid) returns void language plpgsql security definer set search_path='' as $$
 declare v_id uuid; v_left bigint:=p_quantity; v_take bigint;b record;
 begin
 insert into public.stock_reservations(organization_id,branch_id,medicine_id,quantity,actor_id,order_id) values(p_org,p_branch,p_medicine,p_quantity,auth.uid(),p_order) returning id into v_id;
 for b in select id,quantity,reserved from public.inventory_batches where organization_id=p_org and branch_id=p_branch and medicine_id=p_medicine and status='available' and expiry>(now() at time zone 'Asia/Karachi')::date and quantity>reserved order by expiry,id for update loop
 v_take:=least(v_left,b.quantity-b.reserved);if v_take>0 then perform app_private.move_stock(p_org,p_branch,b.id,0,v_take,'order.reserve',p_key);insert into public.stock_reservation_items values(p_org,p_branch,v_id,b.id,v_take);v_left:=v_left-v_take;end if;exit when v_left=0;
 end loop;
 if v_left<>0 then raise exception 'Insufficient eligible stock';end if;
 end
$$;
create function public.create_order(p_org uuid,p_branch uuid,p_address uuid,p_items jsonb,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare v_id uuid; i record; m record; v_total bigint:=0; v_rx boolean:=false; v_status text;
 begin
 if auth.uid() is null or not app_private.retail_available(p_org,p_branch) or not exists(select 1 from public.customer_addresses where id=p_address and user_id=auth.uid()) then raise exception 'Order access denied' using errcode='42501';end if;
 if p_items is null or jsonb_typeof(p_items)<>'array' then raise exception 'Items must be an array';end if;
 if jsonb_array_length(p_items) not between 1 and 30 then raise exception 'Invalid item count';end if;
 v_id:=app_private.begin_request(p_org,p_key,'order.create',jsonb_build_array(p_branch,p_address,p_items));if v_id is not null then return v_id;end if;
 insert into public.orders(organization_id,branch_id,customer_id,address_id,status,total_minor,requires_prescription) values(p_org,p_branch,auth.uid(),p_address,'pending_verification',0,true) returning id into v_id;
 for i in select * from jsonb_to_recordset(p_items) as x(medicine_id uuid,quantity bigint) order by medicine_id loop
 if i.quantity is null or i.quantity not between 1 and 100 then raise exception 'Invalid quantity';end if;
 select * into m from public.medicines where organization_id=p_org and id=i.medicine_id and active and retail_enabled for share;
 if not found then raise exception 'Medicine unavailable';end if;
 v_total:=v_total+m.price_minor*i.quantity;v_rx:=v_rx or m.requires_prescription;
 insert into public.order_items(organization_id,branch_id,order_id,medicine_id,quantity,price_minor,requires_prescription) values(p_org,p_branch,v_id,m.id,i.quantity,m.price_minor,m.requires_prescription);
 end loop;
 if not v_rx then
 for i in select medicine_id,quantity from public.order_items where order_id=v_id order by medicine_id loop perform app_private.reserve_order_item(p_org,p_branch,v_id,i.medicine_id,i.quantity,p_key);end loop;
 end if;
 v_status:=case when v_rx then 'pending_verification' else 'confirmed' end;
 update public.orders set status=v_status,total_minor=v_total,requires_prescription=v_rx where id=v_id;
 insert into public.order_status_history(order_id,status,actor_id) values(v_id,v_status,auth.uid());
 perform app_private.log_event(p_org,p_branch,'order.create',v_id,p_key);perform app_private.finish_request(p_org,p_key,v_id);return v_id;
 end
$$;
create or replace function public.release_stock(p_org uuid,p_branch uuid,p_reservation uuid,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare v_result uuid; r record; b record;
 begin
 perform app_private.require_permission(p_org,p_branch,'inventory.reserve');
 v_result:=app_private.begin_request(p_org,p_key,'release',jsonb_build_array(p_branch,p_reservation)); if v_result is not null then return v_result; end if;
 select * into r from public.stock_reservations where organization_id=p_org and branch_id=p_branch and id=p_reservation for update;
 if not found or r.status<>'active' or r.order_id is not null then raise exception 'Reservation not independently releasable'; end if;
 for b in select batch_id,quantity from public.stock_reservation_items where reservation_id=p_reservation order by batch_id loop perform app_private.move_stock(p_org,p_branch,b.batch_id,0,-b.quantity,'release',p_key); end loop;
 update public.stock_reservations set status='released' where id=p_reservation;
 perform app_private.finish_request(p_org,p_key,p_reservation);perform app_private.log_event(p_org,p_branch,'stock.release',p_reservation,p_key);return p_reservation;
 end
$$;
create function public.cancel_order(p_org uuid,p_order uuid,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare o record;v_id uuid;b record;
 begin
 select * into o from public.orders where organization_id=p_org and id=p_order and customer_id=auth.uid() for update;
 if not found then raise exception 'Order access denied' using errcode='42501';end if;
 v_id:=app_private.begin_request(p_org,p_key,'order.cancel',jsonb_build_array(p_order));if v_id is not null then return v_id;end if;
 if o.status not in ('confirmed','pending_verification') then raise exception 'Order not cancellable';end if;
 for b in select ri.batch_id,sum(ri.quantity)::bigint as quantity from public.stock_reservation_items ri join public.stock_reservations r on r.id=ri.reservation_id where r.order_id=p_order and r.status='active' group by ri.batch_id order by ri.batch_id loop
 perform app_private.move_stock(p_org,o.branch_id,b.batch_id,0,-b.quantity,'order.cancel',p_key);end loop;
 update public.stock_reservations set status='released' where order_id=p_order and status='active';
 update public.orders set status='cancelled' where id=p_order;
 insert into public.order_status_history(order_id,status,actor_id) values(p_order,'cancelled',auth.uid());
 perform app_private.log_event(p_org,o.branch_id,'order.cancel',p_order,p_key);perform app_private.finish_request(p_org,p_key,p_order);return p_order;
 end
$$;
alter table public.customer_addresses enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.order_status_history enable row level security;
revoke all on public.customer_addresses,public.orders,public.order_items,public.order_status_history from public,anon,authenticated;
grant select,insert on public.customer_addresses to authenticated;
grant select on public.orders,public.order_items,public.order_status_history to authenticated;
create policy own_address_read on public.customer_addresses for select to authenticated using(user_id=auth.uid());
create policy own_address_insert on public.customer_addresses for insert to authenticated with check(user_id=auth.uid());
create policy order_read on public.orders for select to authenticated using(customer_id=auth.uid() or app_private.allowed(organization_id,branch_id,'orders.read'));
create policy order_item_read on public.order_items for select to authenticated using(exists(select 1 from public.orders o where o.id=order_id));
create policy order_history_read on public.order_status_history for select to authenticated using(exists(select 1 from public.orders o where o.id=order_id));
revoke all on function app_private.reserve_order_item(uuid,uuid,uuid,uuid,bigint,uuid) from public,anon,authenticated;
revoke all on function public.create_order(uuid,uuid,uuid,jsonb,uuid),public.cancel_order(uuid,uuid,uuid) from public,anon,authenticated;
grant execute on function public.create_order(uuid,uuid,uuid,jsonb,uuid),public.cancel_order(uuid,uuid,uuid) to authenticated;
commit;
