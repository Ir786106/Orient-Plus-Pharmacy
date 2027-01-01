begin;
insert into public.permissions(code) values('procurement.read'),('procurement.create'),('procurement.approve'),('procurement.receive'),('pos.sale'),('pos.refund');
insert into public.role_permissions select r.code,p.code from public.roles r cross join public.permissions p where r.code in ('owner','super_admin','branch_manager') and p.code in ('procurement.read','procurement.create','procurement.approve','procurement.receive','pos.sale','pos.refund');
insert into public.role_permissions values ('procurement_officer','procurement.read'),('procurement_officer','procurement.create'),('procurement_officer','procurement.receive'),('inventory_manager','procurement.receive'),('cashier','pos.sale');
create table public.suppliers (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), code text not null,name text not null, active boolean not null default true, unique(organization_id,id),unique(organization_id,code)
);
create table public.purchase_orders (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null,branch_id uuid not null,supplier_id uuid not null,creator_id uuid not null references public.profiles(id),approved_by uuid references public.profiles(id),status text not null default 'pending' check(status in ('pending','approved','received')),created_at timestamptz not null default now(),
 foreign key(organization_id,branch_id) references public.branches(organization_id,id),foreign key(organization_id,supplier_id) references public.suppliers(organization_id,id),unique(organization_id,branch_id,id),check(approved_by is null or approved_by<>creator_id)
);
create table public.purchase_order_items (
 id uuid primary key default gen_random_uuid(),organization_id uuid not null,branch_id uuid not null,order_id uuid not null,medicine_id uuid not null,quantity bigint not null check(quantity between 1 and 1000000),received bigint not null default 0 check(received between 0 and quantity),unit_cost_minor bigint not null check(unit_cost_minor between 0 and 1000000000),
 foreign key(organization_id,branch_id,order_id) references public.purchase_orders(organization_id,branch_id,id),foreign key(organization_id,medicine_id) references public.medicines(organization_id,id),unique(order_id,medicine_id)
);
create table public.goods_receipts (
 id uuid primary key default gen_random_uuid(),organization_id uuid not null,branch_id uuid not null,order_id uuid not null,item_id uuid not null references public.purchase_order_items(id),batch_id uuid not null,quantity bigint not null check(quantity>0),request_id uuid not null,created_at timestamptz not null default now(),
 foreign key(organization_id,branch_id,order_id) references public.purchase_orders(organization_id,branch_id,id),foreign key(organization_id,branch_id,batch_id) references public.inventory_batches(organization_id,branch_id,id),unique(organization_id,request_id)
);
create function public.create_purchase_order(p_org uuid,p_branch uuid,p_supplier uuid,p_items jsonb,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare v_id uuid;i record;
 begin
 perform app_private.require_permission(p_org,p_branch,'procurement.create');
 if p_items is null or jsonb_typeof(p_items)<>'array' then raise exception 'Items must be an array';end if;
 if jsonb_array_length(p_items) not between 1 and 100 or not exists(select 1 from public.suppliers where organization_id=p_org and id=p_supplier and active) then raise exception 'Invalid purchase';end if;
 v_id:=app_private.begin_request(p_org,p_key,'po.create',jsonb_build_array(p_branch,p_supplier,p_items));if v_id is not null then return v_id;end if;
 insert into public.purchase_orders(organization_id,branch_id,supplier_id,creator_id) values(p_org,p_branch,p_supplier,auth.uid()) returning id into v_id;
 for i in select * from jsonb_to_recordset(p_items) as x(medicine_id uuid,quantity bigint,unit_cost_minor bigint) loop
 if not exists(select 1 from public.medicines where organization_id=p_org and id=i.medicine_id and active) then raise exception 'Medicine unavailable';end if;
 insert into public.purchase_order_items(organization_id,branch_id,order_id,medicine_id,quantity,unit_cost_minor) values(p_org,p_branch,v_id,i.medicine_id,i.quantity,i.unit_cost_minor);
 end loop;
 perform app_private.log_event(p_org,p_branch,'po.create',v_id,p_key);perform app_private.finish_request(p_org,p_key,v_id);return v_id;
 end
$$;
create function public.approve_purchase_order(p_org uuid,p_order uuid,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare o record;v_id uuid;
 begin
 select * into o from public.purchase_orders where organization_id=p_org and id=p_order for update;
 if not found then raise exception 'Purchase unavailable';end if;
 perform app_private.require_permission(p_org,o.branch_id,'procurement.approve');
 v_id:=app_private.begin_request(p_org,p_key,'po.approve',jsonb_build_array(p_order));if v_id is not null then return v_id;end if;
 if o.status<>'pending' or o.creator_id=auth.uid() then raise exception 'Separate approval required';end if;
 update public.purchase_orders set status='approved',approved_by=auth.uid() where id=p_order;
 perform app_private.log_event(p_org,o.branch_id,'po.approve',p_order,p_key);perform app_private.finish_request(p_org,p_key,p_order);return p_order;
 end
$$;
create function public.receive_purchase_item(p_org uuid,p_order uuid,p_item uuid,p_lot text,p_expiry date,p_quantity bigint,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare o record;i record;b record;v_id uuid;
 begin
 select * into o from public.purchase_orders where organization_id=p_org and id=p_order for update;
 if not found then raise exception 'Purchase unavailable';end if;
 perform app_private.require_permission(p_org,o.branch_id,'procurement.receive');
 v_id:=app_private.begin_request(p_org,p_key,'po.receive',jsonb_build_array(p_order,p_item,p_lot,p_expiry,p_quantity));if v_id is not null then return v_id;end if;
 select * into i from public.purchase_order_items where organization_id=p_org and order_id=p_order and id=p_item for update;
 if not found or o.status<>'approved' or p_quantity is null or p_quantity<=0 or p_quantity>i.quantity-i.received or p_expiry is null or p_expiry<=(now() at time zone 'Asia/Karachi')::date or length(trim(coalesce(p_lot,''))) not between 1 and 100 then raise exception 'Invalid purchase receipt';end if;
 insert into public.inventory_batches(organization_id,branch_id,medicine_id,lot,expiry,quantity,unit_cost_minor) values(p_org,o.branch_id,i.medicine_id,p_lot,p_expiry,0,i.unit_cost_minor) on conflict(organization_id,branch_id,medicine_id,lot,expiry) do nothing;
 select * into b from public.inventory_batches where organization_id=p_org and branch_id=o.branch_id and medicine_id=i.medicine_id and lot=p_lot and expiry=p_expiry for update;
 if b.status<>'available' or b.unit_cost_minor is distinct from i.unit_cost_minor then raise exception 'Batch conflict';end if;
 perform app_private.move_stock(p_org,o.branch_id,b.id,p_quantity,0,'purchase.receive',p_key);
 insert into public.goods_receipts(organization_id,branch_id,order_id,item_id,batch_id,quantity,request_id) values(p_org,o.branch_id,p_order,p_item,b.id,p_quantity,p_key) returning id into v_id;
 update public.purchase_order_items set received=received+p_quantity where id=p_item;
 update public.purchase_orders set status='received' where id=p_order and not exists(select 1 from public.purchase_order_items where order_id=p_order and received<quantity);
 perform app_private.log_event(p_org,o.branch_id,'po.receive',v_id,p_key);perform app_private.finish_request(p_org,p_key,v_id);return v_id;
 end
$$;
create table public.sales (
 id uuid primary key default gen_random_uuid(),organization_id uuid not null,branch_id uuid not null,actor_id uuid not null references public.profiles(id),total_minor bigint not null check(total_minor>=0), payment_method text not null check(payment_method='cash'),created_at timestamptz not null default now(),foreign key(organization_id,branch_id) references public.branches(organization_id,id),unique(organization_id,branch_id,id)
);
create table public.sale_items (
 id uuid primary key default gen_random_uuid(),organization_id uuid not null,branch_id uuid not null,sale_id uuid not null,medicine_id uuid not null,quantity bigint not null check(quantity between 1 and 1000),price_minor bigint not null check(price_minor>=0),foreign key(organization_id,branch_id,sale_id) references public.sales(organization_id,branch_id,id),foreign key(organization_id,medicine_id) references public.medicines(organization_id,id),unique(sale_id,medicine_id)
);
create table public.sale_allocations (
 organization_id uuid not null,branch_id uuid not null,sale_item_id uuid not null references public.sale_items(id),batch_id uuid not null,quantity bigint not null check(quantity>0),primary key(sale_item_id,batch_id),foreign key(organization_id,branch_id,batch_id) references public.inventory_batches(organization_id,branch_id,id)
);
create table public.refunds (
 id uuid primary key default gen_random_uuid(),organization_id uuid not null,branch_id uuid not null,sale_id uuid not null unique,amount_minor bigint not null check(amount_minor>=0),actor_id uuid not null references public.profiles(id),reason text not null,created_at timestamptz not null default now(),foreign key(organization_id,branch_id,sale_id) references public.sales(organization_id,branch_id,id)
);
create function public.create_cash_sale(p_org uuid,p_branch uuid,p_items jsonb,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare v_id uuid;v_item uuid;v_total bigint:=0;v_left bigint;v_take bigint;i record;m record;b record;
 begin
 perform app_private.require_permission(p_org,p_branch,'pos.sale');
 if p_items is null or jsonb_typeof(p_items)<>'array' then raise exception 'Items must be an array';end if;
 if jsonb_array_length(p_items) not between 1 and 100 then raise exception 'Invalid number of items';end if;
 v_id:=app_private.begin_request(p_org,p_key,'sale.create',jsonb_build_array(p_branch,p_items));if v_id is not null then return v_id;end if;
 insert into public.sales(organization_id,branch_id,actor_id,total_minor,payment_method) values(p_org,p_branch,auth.uid(),0,'cash') returning id into v_id;
 for i in select * from jsonb_to_recordset(p_items) as x(medicine_id uuid,quantity bigint) order by medicine_id loop
 if i.quantity is null or i.quantity not between 1 and 1000 then raise exception 'Invalid sale quantity';end if;
 select * into m from public.medicines where organization_id=p_org and id=i.medicine_id and active and not requires_prescription for share;
 if not found then raise exception 'Medicine unavailable or prescription required';end if;
 insert into public.sale_items(organization_id,branch_id,sale_id,medicine_id,quantity,price_minor) values(p_org,p_branch,v_id,m.id,i.quantity,m.price_minor) returning id into v_item;
 v_left:=i.quantity;v_total:=v_total+i.quantity*m.price_minor;
 for b in select id,quantity,reserved from public.inventory_batches where organization_id=p_org and branch_id=p_branch and medicine_id=m.id and status='available' and expiry>(now() at time zone 'Asia/Karachi')::date and quantity>reserved order by expiry,id for update loop
 v_take:=least(v_left,b.quantity-b.reserved);if v_take>0 then perform app_private.move_stock(p_org,p_branch,b.id,-v_take,0,'sale.consume',p_key);insert into public.sale_allocations values(p_org,p_branch,v_item,b.id,v_take);v_left:=v_left-v_take;end if;exit when v_left=0;
 end loop;
 if v_left<>0 then raise exception 'Insufficient eligible stock';end if;
 end loop;
 update public.sales set total_minor=v_total where id=v_id;
 perform app_private.log_event(p_org,p_branch,'sale.create',v_id,p_key);perform app_private.finish_request(p_org,p_key,v_id);return v_id;
 end
$$;
-- Financial reversal only. No physical return or restock without quarantine workflow.
create function public.refund_cash_sale(p_org uuid,p_sale uuid,p_reason text,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare s record;v_id uuid;
 begin select * into s from public.sales where organization_id=p_org and id=p_sale for update;
 if not found then raise exception 'Sale unavailable';end if;
 perform app_private.require_permission(p_org,s.branch_id,'pos.refund');
 v_id:=app_private.begin_request(p_org,p_key,'sale.refund',jsonb_build_array(p_sale,p_reason));if v_id is not null then return v_id;end if;
 if length(trim(coalesce(p_reason,''))) not between 1 and 200 then raise exception 'Reason required';end if;
 insert into public.refunds(organization_id,branch_id,sale_id,amount_minor,actor_id,reason) values(p_org,s.branch_id,p_sale,s.total_minor,auth.uid(),p_reason) returning id into v_id;
 perform app_private.log_event(p_org,s.branch_id,'sale.refund',v_id,p_key);perform app_private.finish_request(p_org,p_key,v_id);return v_id;
 end
$$;
alter table public.suppliers enable row level security;
alter table public.purchase_orders enable row level security;
alter table public.purchase_order_items enable row level security;
alter table public.goods_receipts enable row level security;
alter table public.sales enable row level security;
alter table public.sale_items enable row level security;
alter table public.sale_allocations enable row level security;
alter table public.refunds enable row level security;
revoke all on public.suppliers,public.purchase_orders,public.purchase_order_items,public.goods_receipts,public.sales,public.sale_items,public.sale_allocations,public.refunds from public,anon,authenticated;
grant select on public.purchase_orders,public.purchase_order_items,public.goods_receipts,public.sales,public.sale_items,public.sale_allocations,public.refunds to authenticated;
create policy purchase_read on public.purchase_orders for select to authenticated using(app_private.allowed(organization_id,branch_id,'procurement.read') or app_private.allowed(organization_id,branch_id,'procurement.receive'));
create policy purchase_item_read on public.purchase_order_items for select to authenticated using(exists(select 1 from public.purchase_orders o where o.id=order_id));
create policy receipt_read on public.goods_receipts for select to authenticated using(exists(select 1 from public.purchase_orders o where o.id=order_id));
create policy sale_read on public.sales for select to authenticated using(app_private.allowed(organization_id,branch_id,'finance.read') or (actor_id=auth.uid() and app_private.allowed(organization_id,branch_id,'pos.sale')));
create policy sale_item_read on public.sale_items for select to authenticated using(exists(select 1 from public.sales s where s.id=sale_id));
create policy sale_allocation_read on public.sale_allocations for select to authenticated using(exists(select 1 from public.sale_items s where s.id=sale_item_id));
create policy refund_read on public.refunds for select to authenticated using(app_private.allowed(organization_id,branch_id,'finance.read'));
revoke all on function public.create_purchase_order(uuid,uuid,uuid,jsonb,uuid),public.approve_purchase_order(uuid,uuid,uuid),public.receive_purchase_item(uuid,uuid,uuid,text,date,bigint,uuid),public.create_cash_sale(uuid,uuid,jsonb,uuid),public.refund_cash_sale(uuid,uuid,text,uuid) from public,anon,authenticated;
grant execute on function public.create_purchase_order(uuid,uuid,uuid,jsonb,uuid),public.approve_purchase_order(uuid,uuid,uuid),public.receive_purchase_item(uuid,uuid,uuid,text,date,bigint,uuid),public.create_cash_sale(uuid,uuid,jsonb,uuid),public.refund_cash_sale(uuid,uuid,text,uuid) to authenticated;
commit;
