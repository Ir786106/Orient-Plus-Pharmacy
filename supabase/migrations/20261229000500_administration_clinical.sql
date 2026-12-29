begin;
create table public.employees (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id), branch_id uuid not null, employee_code text not null, display_name text not null, department text not null, designation text not null, active boolean not null default true, created_at timestamptz not null default now(), unique(organization_id,id), unique(organization_id,employee_code), foreign key(organization_id,branch_id) references public.branches(organization_id,id)
);
create table public.organization_settings (
 organization_id uuid primary key references public.organizations(id), currency text not null default 'PKR' check(currency='PKR'), timezone text not null default 'Asia/Karachi' check(timezone='Asia/Karachi'), expiry_warning_days integer not null default 30 check(expiry_warning_days between 1 and 365)
);
create table public.notifications (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, target_user_id uuid not null, branch_id uuid, event_key uuid not null, category text not null check(category in ('system','inventory','order','transfer','security','extraction')), created_at timestamptz not null default now(), unique(organization_id,target_user_id,event_key), foreign key(organization_id,target_user_id) references public.memberships(organization_id,user_id), foreign key(organization_id,branch_id) references public.branches(organization_id,id)
);
create table public.notification_reads (
 notification_id uuid primary key references public.notifications(id), user_id uuid not null references public.profiles(id), read_at timestamptz not null default now()
);
create table public.notification_preferences (
 user_id uuid primary key references public.profiles(id), generic_push boolean not null default false, appearance text not null default 'system' check(appearance in ('system','light','dark'))
);
create table public.prescriptions (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, branch_id uuid not null, order_id uuid not null, customer_id uuid not null references public.profiles(id), status text not null default 'unverified' check(status in ('unverified','clarification','rejected')), created_at timestamptz not null default now(), foreign key(organization_id,branch_id,order_id) references public.orders(organization_id,branch_id,id), unique(organization_id,branch_id,id), unique(order_id)
);
create table public.prescription_documents (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, branch_id uuid not null, prescription_id uuid not null, object_path text not null unique, sha256 text not null check(sha256 ~ '^[a-f0-9]{64}$'), mime_type text not null check(mime_type in ('image/jpeg','image/png','application/pdf')), size_bytes bigint not null check(size_bytes between 1 and 10485760), created_at timestamptz not null default now(), foreign key(organization_id,branch_id,prescription_id) references public.prescriptions(organization_id,branch_id,id)
);
create table public.prescription_reviews (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, branch_id uuid not null, prescription_id uuid not null, reviewer_id uuid not null references public.profiles(id), active boolean not null default true, created_at timestamptz not null default now(), foreign key(organization_id,branch_id,prescription_id) references public.prescriptions(organization_id,branch_id,id)
);
create table public.ai_model_versions (
 id uuid primary key default gen_random_uuid(), name text not null, version text not null, artifact_sha256 text not null check(artifact_sha256 ~ '^[a-f0-9]{64}$'), research_only boolean not null default true check(research_only), unique(name,version)
);
create table public.ai_extraction_jobs (
 id uuid primary key default gen_random_uuid(), prescription_document_id uuid not null references public.prescription_documents(id), model_version_id uuid references public.ai_model_versions(id), status text not null default 'queued' check(status in ('queued','running','failed','draft_ready')), created_at timestamptz not null default now()
);
create table public.ocr_evidence_spans (
 id uuid primary key default gen_random_uuid(), job_id uuid not null references public.ai_extraction_jobs(id), page integer not null check(page>0), text_fragment text not null, bbox jsonb not null check(jsonb_typeof(bbox)='array')
);
create table public.ai_extraction_drafts (
 id uuid primary key default gen_random_uuid(), job_id uuid not null references public.ai_extraction_jobs(id), schema_version integer not null default 1 check(schema_version=1), payload jsonb not null check(jsonb_typeof(payload)='object'), created_at timestamptz not null default now()
);
create function app_private.can_read_prescription(p_id uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.prescriptions p join public.orders o on o.id=p.order_id and o.customer_id=p.customer_id where p.id=p_id and (p.customer_id=auth.uid() or (app_private.allowed(p.organization_id,p.branch_id,'clinical.review') and exists(select 1 from public.prescription_reviews r where r.prescription_id=p.id and r.reviewer_id=auth.uid() and r.active))))
$$;
create function app_private.can_read_object(p_path text) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.prescription_documents d where d.object_path=p_path and app_private.can_read_prescription(d.prescription_id))
$$;
revoke all on function app_private.can_read_prescription(uuid),app_private.can_read_object(text) from public,anon,authenticated;
grant execute on function app_private.can_read_prescription(uuid),app_private.can_read_object(text) to authenticated;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('prescriptions','prescriptions',false,10485760,array['image/jpeg','image/png','application/pdf']);
create policy prescription_download on storage.objects for select to authenticated using(bucket_id='prescriptions' and app_private.can_read_object(name));
-- No browser INSERT/UPDATE/DELETE grant for prescription object paths. A controlled, scanned,
-- server-mediated upload pipeline and retention approval are required before opening writes.
alter table public.employees enable row level security;
alter table public.organization_settings enable row level security;
alter table public.notifications enable row level security;
alter table public.notification_reads enable row level security;
alter table public.notification_preferences enable row level security;
alter table public.prescriptions enable row level security;
alter table public.prescription_documents enable row level security;
alter table public.prescription_reviews enable row level security;
alter table public.ai_model_versions enable row level security;
alter table public.ai_extraction_jobs enable row level security;
alter table public.ocr_evidence_spans enable row level security;
alter table public.ai_extraction_drafts enable row level security;
revoke all on public.employees,public.organization_settings,public.notifications,public.notification_reads,public.notification_preferences,public.prescriptions,public.prescription_documents,public.prescription_reviews,public.ai_model_versions,public.ai_extraction_jobs,public.ocr_evidence_spans,public.ai_extraction_drafts from public,anon,authenticated;
grant select on public.employees,public.organization_settings,public.notifications,public.notification_reads,public.notification_preferences,public.prescriptions,public.prescription_documents to authenticated;
grant insert on public.notification_reads to authenticated;
grant insert,update on public.notification_preferences to authenticated;
create policy workforce_read on public.employees for select to authenticated using(app_private.allowed(organization_id,branch_id,'workforce.read'));
create policy settings_read on public.organization_settings for select to authenticated using(app_private.is_member(organization_id));
create policy own_notifications on public.notifications for select to authenticated using(target_user_id=auth.uid() and app_private.is_member(organization_id) and (branch_id is null or app_private.branch_member(organization_id,branch_id)));
create policy own_reads on public.notification_reads for select to authenticated using(user_id=auth.uid() and exists(select 1 from public.notifications n where n.id=notification_id));
create policy own_read_insert on public.notification_reads for insert to authenticated with check(user_id=auth.uid() and exists(select 1 from public.notifications n where n.id=notification_id));
create policy preferences_read on public.notification_preferences for select to authenticated using(user_id=auth.uid());
create policy preferences_insert on public.notification_preferences for insert to authenticated with check(user_id=auth.uid());
create policy preferences_update on public.notification_preferences for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy rx_read on public.prescriptions for select to authenticated using(app_private.can_read_prescription(id));
create policy rx_document_read on public.prescription_documents for select to authenticated using(app_private.can_read_prescription(prescription_id));
create function public.update_org_settings(p_org uuid,p_expiry_days integer,p_key uuid) returns uuid language plpgsql security definer set search_path='' as $$
 declare v_id uuid;
 begin perform app_private.require_permission(p_org,null,'settings.write');
 v_id:=app_private.begin_request(p_org,p_key,'settings.update',jsonb_build_array(p_expiry_days));if v_id is not null then return v_id;end if;
 insert into public.organization_settings(organization_id,expiry_warning_days) values(p_org,p_expiry_days) on conflict(organization_id) do update set expiry_warning_days=excluded.expiry_warning_days;
 perform app_private.log_event(p_org,null,'settings.update',p_org,p_key);perform app_private.finish_request(p_org,p_key,p_org);return p_org;end
$$;
revoke all on function public.update_org_settings(uuid,integer,uuid) from public,anon,authenticated;
grant execute on function public.update_org_settings(uuid,integer,uuid) to authenticated;
commit;
