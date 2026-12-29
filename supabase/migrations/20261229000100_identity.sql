begin;
create schema if not exists app_private;
revoke all on schema app_private from public;
grant usage on schema app_private to authenticated;

create table public.organizations (
 id uuid primary key default gen_random_uuid(), name text not null check(length(trim(name)) between 1 and 150), active boolean not null default true, created_at timestamptz not null default now()
);
create table public.branches (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), code text not null check(length(trim(code)) between 1 and 30), name text not null, active boolean not null default true, created_at timestamptz not null default now(), unique(organization_id,id), unique(organization_id,code)
);
create table public.profiles (
 id uuid primary key references auth.users(id) on delete restrict, display_name text not null default '', created_at timestamptz not null default now()
);
create table public.memberships (
 organization_id uuid not null references public.organizations(id), user_id uuid not null references public.profiles(id), active boolean not null default true, created_at timestamptz not null default now(), primary key(organization_id,user_id)
);
create table public.roles (code text primary key, name text not null, organization_wide boolean not null default false);
create table public.permissions (code text primary key);
create table public.role_permissions (
 role_code text references public.roles(code), permission_code text references public.permissions(code), primary key(role_code,permission_code)
);
create table public.user_role_assignments (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, user_id uuid not null, role_code text not null references public.roles(code), branch_id uuid, active boolean not null default true, created_at timestamptz not null default now(),
 foreign key(organization_id,user_id) references public.memberships(organization_id,user_id),
 foreign key(organization_id,branch_id) references public.branches(organization_id,id),
 check((role_code in ('owner','super_admin')) = (branch_id is null)),
 unique nulls not distinct(organization_id,user_id,role_code,branch_id)
);
create table public.pharmacist_credentials (
 organization_id uuid not null, user_id uuid not null, branch_id uuid not null, qualification_reference text not null, verified_at timestamptz not null, expires_at timestamptz not null, revoked boolean not null default false,
 primary key(organization_id,user_id,branch_id),
 foreign key(organization_id,user_id) references public.memberships(organization_id,user_id),
 foreign key(organization_id,branch_id) references public.branches(organization_id,id),
 check(expires_at>verified_at)
);
create table public.audit_logs (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), branch_id uuid, actor_id uuid not null references public.profiles(id), action text not null, entity_id uuid not null, correlation_id uuid not null, created_at timestamptz not null default now(),
 foreign key(organization_id,branch_id) references public.branches(organization_id,id)
);
create index audit_scope_idx on public.audit_logs(organization_id,branch_id,created_at desc);
create index assignment_actor_idx on public.user_role_assignments(user_id,organization_id,branch_id) where active;
insert into public.roles(code,name,organization_wide) values
 ('owner','Owner',true),('super_admin','Super Admin',true),('branch_manager','Branch Manager',false),('pharmacist','Pharmacist',false),('cashier','Cashier',false),('inventory_manager','Inventory Manager',false),('procurement_officer','Procurement Officer',false),('accountant','Accountant',false),('hr_manager','HR Manager',false),('customer_support','Customer Support',false),('delivery_manager','Delivery Manager',false),('delivery_rider','Delivery Rider',false),('auditor','Auditor',false);
insert into public.permissions(code) values ('catalog.read'),('inventory.read'),('inventory.adjust'),('inventory.reserve'),('transfer.create'),('transfer.approve'),('transfer.dispatch'),('transfer.receive'),('transfer.reconcile'),('roles.assign'),('workforce.read'),('audit.read'),('finance.read'),('orders.read'),('settings.write'),('clinical.review');
insert into public.role_permissions select r.code,p.code from public.roles r cross join public.permissions p where r.code in ('owner','super_admin') and p.code <> 'clinical.review' and (r.code='owner' or p.code<>'roles.assign');
insert into public.role_permissions values
 ('branch_manager','catalog.read'),('branch_manager','inventory.read'),('branch_manager','inventory.adjust'),('branch_manager','inventory.reserve'),('branch_manager','transfer.create'),('branch_manager','transfer.approve'),('branch_manager','transfer.dispatch'),('branch_manager','transfer.receive'),('branch_manager','transfer.reconcile'),('branch_manager','workforce.read'),('branch_manager','finance.read'),('branch_manager','orders.read'),('branch_manager','audit.read'),
 ('pharmacist','catalog.read'),('pharmacist','clinical.review'),('cashier','catalog.read'),('inventory_manager','inventory.read'),('inventory_manager','inventory.adjust'),('inventory_manager','inventory.reserve'),('inventory_manager','transfer.create'),('inventory_manager','transfer.dispatch'),('inventory_manager','transfer.receive'),('procurement_officer','catalog.read'),('accountant','finance.read'),('hr_manager','workforce.read'),('customer_support','orders.read'),('delivery_manager','orders.read'),('auditor','audit.read');

create function app_private.is_member(p_org uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.memberships m join public.organizations o on o.id=m.organization_id where m.organization_id=p_org and m.user_id=auth.uid() and m.active and o.active)
$$;
create function app_private.allowed(p_org uuid,p_branch uuid,p_permission text) returns boolean language sql stable security definer set search_path='' as $$
 select app_private.is_member(p_org) and
 (p_branch is null or exists(select 1 from public.branches b where b.organization_id=p_org and b.id=p_branch and b.active)) and
 exists(select 1 from public.user_role_assignments a join public.roles r on r.code=a.role_code join public.role_permissions rp on rp.role_code=r.code
 where a.organization_id=p_org and a.user_id=auth.uid() and a.active and rp.permission_code=p_permission
 and (r.organization_wide or (p_branch is not null and a.branch_id=p_branch))
 and (p_permission<>'clinical.review' or (a.role_code='pharmacist' and exists(select 1 from public.pharmacist_credentials q where q.organization_id=p_org and q.user_id=auth.uid() and q.branch_id=p_branch and not q.revoked and q.verified_at<=now() and q.expires_at>now()))))
$$;
create function app_private.branch_member(p_org uuid,p_branch uuid) returns boolean language sql stable security definer set search_path='' as $$
 select app_private.is_member(p_org) and exists(select 1 from public.user_role_assignments a join public.roles r on r.code=a.role_code where a.organization_id=p_org and a.user_id=auth.uid() and a.active and (r.organization_wide or a.branch_id=p_branch))
$$;
create function app_private.require_permission(p_org uuid,p_branch uuid,p_permission text) returns void language plpgsql security definer set search_path='' as $$
 begin if not app_private.allowed(p_org,p_branch,p_permission) then raise exception 'Access denied' using errcode='42501'; end if; end
$$;
create function app_private.log_event(p_org uuid,p_branch uuid,p_action text,p_entity uuid,p_correlation uuid) returns void language sql security definer set search_path='' as $$
 insert into public.audit_logs(organization_id,branch_id,actor_id,action,entity_id,correlation_id) values(p_org,p_branch,auth.uid(),p_action,p_entity,p_correlation)
$$;
revoke all on all functions in schema app_private from public,anon,authenticated;
grant execute on function app_private.is_member(uuid),app_private.allowed(uuid,uuid,text),app_private.branch_member(uuid,uuid) to authenticated;
create function app_private.new_profile() returns trigger language plpgsql security definer set search_path='' as $$
 begin insert into public.profiles(id) values(new.id) on conflict do nothing; return new; end
$$;
revoke all on function app_private.new_profile() from public,anon,authenticated;
create trigger orient_profile after insert on auth.users for each row execute function app_private.new_profile();

alter table public.organizations enable row level security;
alter table public.branches enable row level security;
alter table public.profiles enable row level security;
alter table public.memberships enable row level security;
alter table public.roles enable row level security;
alter table public.permissions enable row level security;
alter table public.role_permissions enable row level security;
alter table public.user_role_assignments enable row level security;
alter table public.pharmacist_credentials enable row level security;
alter table public.audit_logs enable row level security;
revoke all on public.organizations,public.branches,public.profiles,public.memberships,public.roles,public.permissions,public.role_permissions,public.user_role_assignments,public.pharmacist_credentials,public.audit_logs from public,anon,authenticated;
grant select on public.organizations,public.branches,public.profiles,public.memberships,public.roles,public.permissions,public.role_permissions,public.user_role_assignments,public.audit_logs to authenticated;
create policy org_read on public.organizations for select to authenticated using(app_private.is_member(id));
create policy branch_read on public.branches for select to authenticated using(app_private.branch_member(organization_id,id));
create policy profile_read on public.profiles for select to authenticated using(id=auth.uid());
create policy membership_read on public.memberships for select to authenticated using(user_id=auth.uid());
create policy role_read on public.roles for select to authenticated using(true);
create policy permission_read on public.permissions for select to authenticated using(true);
create policy role_permission_read on public.role_permissions for select to authenticated using(true);
create policy assignments_read on public.user_role_assignments for select to authenticated using(user_id=auth.uid() and app_private.is_member(organization_id));
create policy audit_read on public.audit_logs for select to authenticated using(app_private.allowed(organization_id,branch_id,'audit.read'));

create function public.assign_branch_role(p_org uuid,p_branch uuid,p_target uuid,p_role text) returns uuid language plpgsql security definer set search_path='' as $$
 declare v_id uuid;
 begin
 perform app_private.require_permission(p_org,null,'roles.assign');
 if p_target=auth.uid() or p_role in ('owner','super_admin') or p_branch is null or not exists(select 1 from public.memberships m where m.organization_id=p_org and m.user_id=p_target and m.active) then raise exception 'Assignment denied' using errcode='42501'; end if;
 insert into public.user_role_assignments(organization_id,user_id,role_code,branch_id) values(p_org,p_target,p_role,p_branch) returning id into v_id;
 perform app_private.log_event(p_org,p_branch,'role.assign',v_id,v_id); return v_id;
 end
$$;
revoke all on function public.assign_branch_role(uuid,uuid,uuid,text) from public,anon,authenticated;
grant execute on function public.assign_branch_role(uuid,uuid,uuid,text) to authenticated;
commit;
