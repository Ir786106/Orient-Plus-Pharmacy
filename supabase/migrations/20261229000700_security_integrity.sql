begin;
-- Preserve the original six migration files. Tighten lineage constraints for
-- trusted writers as well as RPCs; fail migration on inconsistent existing data.
alter table public.orders add constraint orders_customer_scope_unique unique(organization_id,branch_id,id,customer_id);
alter table public.prescriptions add constraint prescription_customer_order_fk foreign key(organization_id,branch_id,order_id,customer_id) references public.orders(organization_id,branch_id,id,customer_id);
alter table public.stock_transfer_items add constraint transfer_item_scope_unique unique(organization_id,transfer_id,id);
alter table public.stock_transfer_events add constraint transfer_event_item_scope_fk foreign key(organization_id,transfer_id,item_id) references public.stock_transfer_items(organization_id,transfer_id,id);
alter table public.purchase_order_items add constraint po_item_scope_unique unique(organization_id,branch_id,order_id,id);
alter table public.goods_receipts add constraint receipt_item_scope_fk foreign key(organization_id,branch_id,order_id,item_id) references public.purchase_order_items(organization_id,branch_id,order_id,id);
alter table public.sale_items add constraint sale_item_scope_unique unique(organization_id,branch_id,id);
alter table public.sale_allocations add constraint allocation_item_scope_fk foreign key(organization_id,branch_id,sale_item_id) references public.sale_items(organization_id,branch_id,id);

-- Disabled branches must not grant staff visibility, even if an assignment
-- is retained for historical purposes. Retail policies remain independent.
create or replace function app_private.branch_member(p_org uuid,p_branch uuid) returns boolean language sql stable security definer set search_path='' as $$
 select app_private.is_member(p_org)
 and exists(select 1 from public.branches b where b.organization_id=p_org and b.id=p_branch and b.active)
 and exists(select 1 from public.user_role_assignments a join public.roles r on r.code=a.role_code where a.organization_id=p_org and a.user_id=auth.uid() and a.active and (r.organization_wide or a.branch_id=p_branch))
$$;
revoke all on function app_private.branch_member(uuid,uuid) from public,anon,authenticated;
grant execute on function app_private.branch_member(uuid,uuid) to authenticated;
create or replace function public.assign_branch_role(p_org uuid,p_branch uuid,p_target uuid,p_role text) returns uuid language plpgsql security definer set search_path='' as $$
 declare v_id uuid;
 begin
 perform app_private.require_permission(p_org,null,'roles.assign');
 if p_target is null or p_target=auth.uid() or p_role is null or p_role in ('owner','super_admin') or p_branch is null or not exists(select 1 from public.branches b where b.organization_id=p_org and b.id=p_branch and b.active) or not exists(select 1 from public.memberships m where m.organization_id=p_org and m.user_id=p_target and m.active) then raise exception 'Assignment denied' using errcode='42501';end if;
 insert into public.user_role_assignments(organization_id,user_id,role_code,branch_id) values(p_org,p_target,p_role,p_branch) returning id into v_id;
 perform app_private.log_event(p_org,p_branch,'role.assign',v_id,v_id);return v_id;
 end
$$;
revoke all on function public.assign_branch_role(uuid,uuid,uuid,text) from public,anon,authenticated;
grant execute on function public.assign_branch_role(uuid,uuid,uuid,text) to authenticated;

-- Defense in depth against future permissive storage policies. Keep writes
-- closed until a scanned, server-mediated upload pipeline is implemented.
create policy prescription_read_guard on storage.objects as restrictive for select to authenticated using(bucket_id<>'prescriptions' or app_private.can_read_object(name));
create policy prescription_anon_guard on storage.objects as restrictive for select to anon using(bucket_id<>'prescriptions');
create policy prescription_insert_guard on storage.objects as restrictive for insert to anon,authenticated with check(bucket_id<>'prescriptions');
create policy prescription_update_guard on storage.objects as restrictive for update to anon,authenticated using(bucket_id<>'prescriptions') with check(bucket_id<>'prescriptions');
create policy prescription_delete_guard on storage.objects as restrictive for delete to anon,authenticated using(bucket_id<>'prescriptions');
commit;
