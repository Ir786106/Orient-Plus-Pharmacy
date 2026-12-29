begin;
create extension if not exists pgtap with schema extensions;
set local search_path=public,extensions;
select plan(28);
-- Disposable local synthetic fixtures. All changes roll back; no login passwords.
insert into auth.users(id,email) values
 ('51000000-0000-4000-8000-000000000001','b-owner@example.invalid'),
 ('51000000-0000-4000-8000-000000000002','b-other-owner@example.invalid'),
 ('51000000-0000-4000-8000-000000000003','b-pharmacist@example.invalid'),
 ('51000000-0000-4000-8000-000000000004','b-rider@example.invalid'),
 ('51000000-0000-4000-8000-000000000005','b-customer@example.invalid'),
 ('51000000-0000-4000-8000-000000000006','b-other-customer@example.invalid'),
 ('51000000-0000-4000-8000-000000000007','b-suspended@example.invalid'),
 ('51000000-0000-4000-8000-000000000008','b-cashier@example.invalid'),
 ('51000000-0000-4000-8000-000000000009','b-auditor@example.invalid');
insert into public.organizations(id,name) values('11000000-0000-4000-8000-000000000001','Phase 5B isolated tenant');
insert into public.branches(id,organization_id,code,name,active) values
 ('21000000-0000-4000-8000-000000000001','11000000-0000-4000-8000-000000000001','B','Other tenant branch',true),
 ('21000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000001','CLOSED','Inactive demo branch',false);
insert into public.memberships(organization_id,user_id,active) values
 ('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000001',true),
 ('11000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000002',true),
 ('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000003',true),
 ('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000004',true),
 ('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000007',false),
 ('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000008',true),
 ('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000009',true);
insert into public.user_role_assignments(organization_id,user_id,role_code,branch_id) values
 ('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000001','owner',null),
 ('11000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000002','owner',null),
 ('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000003','pharmacist','20000000-0000-4000-8000-000000000001'),
 ('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000004','delivery_rider','20000000-0000-4000-8000-000000000001'),
 ('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000007','owner',null),
 ('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000008','cashier','20000000-0000-4000-8000-000000000001'),
 ('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000009','auditor','20000000-0000-4000-8000-000000000001');
insert into public.pharmacist_credentials values('10000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000003','20000000-0000-4000-8000-000000000001','SYNTHETIC',now()-interval '1 day',now()+interval '1 day',false);
insert into public.customer_addresses(id,user_id,address) values('61000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000005','Synthetic address B');
insert into public.orders(id,organization_id,branch_id,customer_id,address_id,status,total_minor,requires_prescription) values('81000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000005','61000000-0000-4000-8000-000000000001','pending_verification',25000,true);
insert into public.prescriptions(id,organization_id,branch_id,order_id,customer_id) values('82000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','81000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000005');
insert into public.prescription_documents(organization_id,branch_id,prescription_id,object_path,sha256,mime_type,size_bytes) values('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','82000000-0000-4000-8000-000000000001','synthetic/phase5b.pdf',repeat('a',64),'application/pdf',100);
insert into public.prescription_reviews(organization_id,branch_id,prescription_id,reviewer_id) values('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','82000000-0000-4000-8000-000000000001','51000000-0000-4000-8000-000000000003');
insert into storage.objects(bucket_id,name) values('prescriptions','synthetic/phase5b.pdf');
select ok(not (select public from storage.buckets where id='prescriptions'),'prescription bucket private');
select ok(not has_function_privilege('anon','public.create_order(uuid,uuid,uuid,jsonb,uuid)','EXECUTE'),'anonymous order RPC denied');
select ok(not has_function_privilege('authenticated','app_private.move_stock(uuid,uuid,uuid,bigint,bigint,text,uuid)','EXECUTE'),'private stock mutator inaccessible');
select ok(not has_table_privilege('authenticated','public.ai_extraction_drafts','INSERT'),'AI draft write inaccessible to clients');
set local role authenticated;
do $$ begin perform set_config('request.jwt.claim.sub','51000000-0000-4000-8000-000000000001',true);end $$;
select is((select count(*) from public.organizations where id='11000000-0000-4000-8000-000000000001'),0::bigint,'owner cannot read other private tenant');
select is(app_private.branch_member('10000000-0000-4000-8000-000000000001','21000000-0000-4000-8000-000000000002'),false,'inactive branch not scoped');
select throws_ok($q$select public.assign_branch_role('10000000-0000-4000-8000-000000000001','21000000-0000-4000-8000-000000000002','51000000-0000-4000-8000-000000000008','cashier')$q$,'42501',null,'assignment to inactive branch denied');
select is((select count(*) from public.prescription_documents),0::bigint,'owner cannot read clinical document');
select is((select count(*) from storage.objects where bucket_id='prescriptions'),0::bigint,'owner cannot read storage object');
do $$ begin perform set_config('request.jwt.claim.sub','51000000-0000-4000-8000-000000000002',true);end $$;
select is((select count(*) from public.inventory_batches),0::bigint,'other tenant owner cannot read demo inventory');
select throws_ok($q$select public.adjust_stock('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','40000000-0000-4000-8000-000000000001',1,'Synthetic','71000000-0000-4000-8000-000000000001')$q$,'42501',null,'other tenant cannot adjust stock');
do $$ begin perform set_config('request.jwt.claim.sub','51000000-0000-4000-8000-000000000007',true);end $$;
select is((select count(*) from public.inventory_batches),0::bigint,'suspended membership loses inventory access');
select is((select count(*) from public.user_role_assignments),0::bigint,'suspended membership loses role scope');
do $$ begin perform set_config('request.jwt.claim.sub','51000000-0000-4000-8000-000000000004',true);end $$;
select is((select count(*) from public.prescription_documents),0::bigint,'rider cannot read prescriptions');
select is((select count(*) from storage.objects where bucket_id='prescriptions'),0::bigint,'rider cannot read storage object');
do $$ begin perform set_config('request.jwt.claim.sub','51000000-0000-4000-8000-000000000003',true);end $$;
select is((select count(*) from public.prescription_documents),1::bigint,'assigned qualified pharmacist can read metadata');
select is((select count(*) from storage.objects where bucket_id='prescriptions'),1::bigint,'assigned qualified pharmacist can read storage object');
select is(app_private.allowed('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000002','clinical.review'),false,'pharmacist is branch scoped');
do $$ begin perform set_config('request.jwt.claim.sub','51000000-0000-4000-8000-000000000005',true);end $$;
select is((select count(*) from public.prescription_documents),1::bigint,'customer reads own metadata');
select is((select count(*) from storage.objects where bucket_id='prescriptions'),1::bigint,'customer reads own object');
select throws_ok($q$insert into storage.objects(bucket_id,name) values('prescriptions','synthetic/unauthorized.pdf')$q$,'42501',null,'customer direct upload blocked');
select throws_ok($q$update public.prescriptions set status='rejected'$q$,'42501',null,'customer cannot change review state');
do $$ begin perform set_config('request.jwt.claim.sub','51000000-0000-4000-8000-000000000006',true);end $$;
select is((select count(*) from public.orders),0::bigint,'other customer cannot read order');
select is((select count(*) from storage.objects where bucket_id='prescriptions'),0::bigint,'other customer cannot read object');
do $$ begin perform set_config('request.jwt.claim.sub','51000000-0000-4000-8000-000000000008',true);end $$;
select is(app_private.allowed('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','pos.refund'),false,'cashier cannot refund');
do $$ begin perform set_config('request.jwt.claim.sub','51000000-0000-4000-8000-000000000009',true);end $$;
select is(app_private.allowed('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','audit.read'),true,'auditor scope allowed');
select is(app_private.allowed('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','inventory.adjust'),false,'auditor cannot adjust stock');
reset role;
update public.pharmacist_credentials set revoked=true where user_id='51000000-0000-4000-8000-000000000003';
set local role authenticated;
do $$ begin perform set_config('request.jwt.claim.sub','51000000-0000-4000-8000-000000000003',true);end $$;
select is((select count(*) from storage.objects where bucket_id='prescriptions'),0::bigint,'revocation immediately removes document access');
select * from finish();
rollback;
