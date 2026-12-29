begin;
create table public.stock_transfers (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, source_branch_id uuid not null, destination_branch_id uuid not null, creator_id uuid not null references public.profiles(id), approved_by uuid references public.profiles(id), dispatched_by uuid references public.profiles(id), status text not null default 'pending' check(status in ('pending','approved','in_transit','received','reconciled')), created_at timestamptz not null default now(),
 foreign key(organization_id,source_branch_id) references public.branches(organization_id,id), foreign key(organization_id,destination_branch_id) references public.branches(organization_id,id), check(source_branch_id<>destination_branch_id), check(approved_by is null or approved_by<>creator_id), unique(organization_id,id), unique(organization_id,source_branch_id,id)
);
create table public.stock_transfer_items (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, source_branch_id uuid not null, transfer_id uuid not null, source_batch_id uuid not null, quantity bigint not null check(quantity between 1 and 1000000), received bigint not null default 0, discrepancy bigint not null default 0, check(received>=0 and discrepancy>=0 and received+discrepancy<=quantity),
 foreign key(organization_id,source_branch_id,transfer_id) references public.stock_transfers(organization_id,source_branch_id,id),
 foreign key(organization_id,source_branch_id,source_batch_id) references public.inventory_batches(organization_id,branch_id,id), unique(transfer_id,source_batch_id)
);
create table public.stock_transfer_events (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, transfer_id uuid not null, item_id uuid references public.stock_transfer_items(id), actor_id uuid not null references public.profiles(id), event_type text not null, quantity bigint, reason text, request_id uuid not null, created_at timestamptz not null default now(),
 foreign key(organization_id,transfer_id) references public.stock_transfers(organization_id,id), unique(organization_id,request_id)
);
create index transfer_scope_idx on public.stock_transfers(organization_id,source_branch_id,destination_branch_id,status);
create function app_private.transfer_event(p_org uuid,p_transfer uuid,p_item uuid,p_type text,p_qty bigint,p_reason text,p_key uuid) returns void language sql security definer set search_path='' as $$
 insert into public.stock_transfer_events(organization_id,transfer_id,item_id,actor_id,event_type,quantity,reason,request_id) values(p_org,p_transfer,p_item,auth.uid(),p_type,p_qty,p_reason,p_key)
$$;
create function public.create_transfer(p_org uuid,p_source uuid,p_destination uuid,p_items jsonb,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare v_id uuid; i record;
 begin
 perform app_private.require_permission(p_org,p_source,'transfer.create');
 if p_source=p_destination or not exists(select 1 from public.branches where organization_id=p_org and id=p_destination and active) then raise exception 'Invalid destination';end if;
 if p_items is null or jsonb_typeof(p_items)<>'array' then raise exception 'Items must be an array';end if;
 if jsonb_array_length(p_items) not between 1 and 100 then raise exception 'Invalid number of items';end if;
 v_id:=app_private.begin_request(p_org,p_key,'transfer.create',jsonb_build_array(p_source,p_destination,p_items));if v_id is not null then return v_id;end if;
 insert into public.stock_transfers(organization_id,source_branch_id,destination_branch_id,creator_id) values(p_org,p_source,p_destination,auth.uid()) returning id into v_id;
 for i in select * from jsonb_to_recordset(p_items) as x(batch_id uuid, quantity bigint) loop
 if i.quantity is null or i.quantity not between 1 and 1000000 or not exists(select 1 from public.inventory_batches b where b.organization_id=p_org and b.branch_id=p_source and b.id=i.batch_id and b.status='available' and b.expiry>(now() at time zone 'Asia/Karachi')::date and b.quantity-b.reserved>=i.quantity) then raise exception 'Invalid or insufficient source batch';end if;
 insert into public.stock_transfer_items(organization_id,source_branch_id,transfer_id,source_batch_id,quantity) values(p_org,p_source,v_id,i.batch_id,i.quantity);
 end loop;
 perform app_private.transfer_event(p_org,v_id,null,'created',null,null,p_key);perform app_private.log_event(p_org,p_source,'transfer.create',v_id,p_key);perform app_private.finish_request(p_org,p_key,v_id);return v_id;
 end
$$;
create function public.approve_transfer(p_org uuid,p_transfer uuid,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare t record; v_id uuid;
 begin
 select * into t from public.stock_transfers where organization_id=p_org and id=p_transfer for update;
 if not found then raise exception 'Transfer unavailable';end if;
 perform app_private.require_permission(p_org,t.source_branch_id,'transfer.approve');
 v_id:=app_private.begin_request(p_org,p_key,'transfer.approve',jsonb_build_array(p_transfer));if v_id is not null then return v_id;end if;
 if t.status<>'pending' or t.creator_id=auth.uid() then raise exception 'Separate approver required';end if;
 update public.stock_transfers set status='approved',approved_by=auth.uid() where id=p_transfer;
 perform app_private.transfer_event(p_org,p_transfer,null,'approved',null,null,p_key);perform app_private.log_event(p_org,t.source_branch_id,'transfer.approve',p_transfer,p_key);perform app_private.finish_request(p_org,p_key,p_transfer);return p_transfer;
 end
$$;
create function public.dispatch_transfer(p_org uuid,p_transfer uuid,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare t record; i record; b record; v_id uuid;
 begin
 select * into t from public.stock_transfers where organization_id=p_org and id=p_transfer for update;
 if not found then raise exception 'Transfer unavailable';end if;
 perform app_private.require_permission(p_org,t.source_branch_id,'transfer.dispatch');
 v_id:=app_private.begin_request(p_org,p_key,'transfer.dispatch',jsonb_build_array(p_transfer));if v_id is not null then return v_id;end if;
 if t.status<>'approved' or not exists(select 1 from public.branches where organization_id=p_org and id=t.destination_branch_id and active) then raise exception 'Transfer not dispatchable';end if;
 for i in select * from public.stock_transfer_items where transfer_id=p_transfer order by source_batch_id loop
 select * into b from public.inventory_batches where organization_id=p_org and branch_id=t.source_branch_id and id=i.source_batch_id for update;
 if b.status<>'available' or b.expiry<=(now() at time zone 'Asia/Karachi')::date or b.quantity-b.reserved<i.quantity then raise exception 'Source unavailable';end if;
 perform app_private.move_stock(p_org,t.source_branch_id,i.source_batch_id,-i.quantity,0,'transfer.dispatch',p_key);
 end loop;
 update public.stock_transfers set status='in_transit',dispatched_by=auth.uid() where id=p_transfer;
 perform app_private.transfer_event(p_org,p_transfer,null,'dispatched',null,null,p_key);perform app_private.log_event(p_org,t.source_branch_id,'transfer.dispatch',p_transfer,p_key);perform app_private.finish_request(p_org,p_key,p_transfer);return p_transfer;
 end
$$;
create function app_private.settle_transfer(p_transfer uuid) returns void language sql security definer set search_path='' as $$
 update public.stock_transfers set status=case when exists(select 1 from public.stock_transfer_items where transfer_id=p_transfer and discrepancy>0) then 'reconciled' else 'received' end
 where id=p_transfer and not exists(select 1 from public.stock_transfer_items where transfer_id=p_transfer and received+discrepancy<quantity)
$$;
create function public.receive_transfer_item(p_org uuid,p_transfer uuid,p_item uuid,p_quantity bigint,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare t record;i record;b record;d record;v_id uuid;
 begin
 select * into t from public.stock_transfers where organization_id=p_org and id=p_transfer for update;
 if not found then raise exception 'Transfer unavailable';end if;
 perform app_private.require_permission(p_org,t.destination_branch_id,'transfer.receive');
 v_id:=app_private.begin_request(p_org,p_key,'transfer.receive',jsonb_build_array(p_transfer,p_item,p_quantity));if v_id is not null then return v_id;end if;
 select * into i from public.stock_transfer_items where organization_id=p_org and transfer_id=p_transfer and id=p_item for update;
 if not found or t.status<>'in_transit' or p_quantity is null or p_quantity<=0 or p_quantity>i.quantity-i.received-i.discrepancy then raise exception 'Invalid receipt';end if;
 select * into b from public.inventory_batches where organization_id=p_org and branch_id=t.source_branch_id and id=i.source_batch_id for update;
 if b.status<>'available' or b.expiry<=(now() at time zone 'Asia/Karachi')::date then raise exception 'Source lot blocked or expired';end if;
 insert into public.inventory_batches(organization_id,branch_id,medicine_id,lot,expiry,quantity,unit_cost_minor) values(p_org,t.destination_branch_id,b.medicine_id,b.lot,b.expiry,0,b.unit_cost_minor) on conflict(organization_id,branch_id,medicine_id,lot,expiry) do nothing;
 select * into d from public.inventory_batches where organization_id=p_org and branch_id=t.destination_branch_id and medicine_id=b.medicine_id and lot=b.lot and expiry=b.expiry for update;
 if d.status<>'available' or d.unit_cost_minor is distinct from b.unit_cost_minor then raise exception 'Destination batch conflict';end if;
 perform app_private.move_stock(p_org,t.destination_branch_id,d.id,p_quantity,0,'transfer.receive',p_key);
 update public.stock_transfer_items set received=received+p_quantity where id=p_item;perform app_private.settle_transfer(p_transfer);
 perform app_private.transfer_event(p_org,p_transfer,p_item,'received',p_quantity,null,p_key);perform app_private.log_event(p_org,t.destination_branch_id,'transfer.receive',p_transfer,p_key);perform app_private.finish_request(p_org,p_key,p_item);return p_item;
 end
$$;
create function public.reconcile_transfer_loss(p_org uuid,p_transfer uuid,p_item uuid,p_quantity bigint,p_reason text,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare t record;i record;v_id uuid;
 begin
 select * into t from public.stock_transfers where organization_id=p_org and id=p_transfer for update;
 if not found then raise exception 'Transfer unavailable';end if;
 perform app_private.require_permission(p_org,t.source_branch_id,'transfer.reconcile');perform app_private.require_permission(p_org,t.destination_branch_id,'transfer.reconcile');
 v_id:=app_private.begin_request(p_org,p_key,'transfer.loss',jsonb_build_array(p_transfer,p_item,p_quantity,p_reason));if v_id is not null then return v_id;end if;
 select * into i from public.stock_transfer_items where organization_id=p_org and transfer_id=p_transfer and id=p_item for update;
 if not found or t.status<>'in_transit' or auth.uid()=t.creator_id or auth.uid()=t.dispatched_by or p_quantity is null or p_quantity<=0 or p_quantity>i.quantity-i.received-i.discrepancy or length(trim(coalesce(p_reason,''))) not between 1 and 200 then raise exception 'Invalid discrepancy resolution';end if;
 update public.stock_transfer_items set discrepancy=discrepancy+p_quantity where id=p_item;perform app_private.settle_transfer(p_transfer);
 perform app_private.transfer_event(p_org,p_transfer,p_item,'loss_reconciled',p_quantity,p_reason,p_key);perform app_private.log_event(p_org,t.source_branch_id,'transfer.loss',p_transfer,p_key);perform app_private.finish_request(p_org,p_key,p_item);return p_item;
 end
$$;
alter table public.stock_transfers enable row level security;
alter table public.stock_transfer_items enable row level security;
alter table public.stock_transfer_events enable row level security;
revoke all on public.stock_transfers,public.stock_transfer_items,public.stock_transfer_events from public,anon,authenticated;
grant select on public.stock_transfers,public.stock_transfer_items,public.stock_transfer_events to authenticated;
create policy transfer_read on public.stock_transfers for select to authenticated using(app_private.allowed(organization_id,source_branch_id,'inventory.read') or app_private.allowed(organization_id,destination_branch_id,'inventory.read'));
create policy transfer_item_read on public.stock_transfer_items for select to authenticated using(exists(select 1 from public.stock_transfers t where t.id=transfer_id));
create policy transfer_event_read on public.stock_transfer_events for select to authenticated using(exists(select 1 from public.stock_transfers t where t.id=transfer_id));
revoke all on function app_private.transfer_event(uuid,uuid,uuid,text,bigint,text,uuid),app_private.settle_transfer(uuid) from public,anon,authenticated;
revoke all on function public.create_transfer(uuid,uuid,uuid,jsonb,uuid),public.approve_transfer(uuid,uuid,uuid),public.dispatch_transfer(uuid,uuid,uuid),public.receive_transfer_item(uuid,uuid,uuid,bigint,uuid),public.reconcile_transfer_loss(uuid,uuid,uuid,bigint,text,uuid) from public,anon,authenticated;
grant execute on function public.create_transfer(uuid,uuid,uuid,jsonb,uuid),public.approve_transfer(uuid,uuid,uuid),public.dispatch_transfer(uuid,uuid,uuid),public.receive_transfer_item(uuid,uuid,uuid,bigint,uuid),public.reconcile_transfer_loss(uuid,uuid,uuid,bigint,text,uuid) to authenticated;
commit;
