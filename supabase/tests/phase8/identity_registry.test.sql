begin;
create extension if not exists pgtap with schema extensions;
set local search_path=public,extensions;
select plan(16);
insert into auth.users(id,email) values
 ('58000000-0000-4000-8000-000000000001','identity-a@example.invalid'),
 ('58000000-0000-4000-8000-000000000002','identity-b@example.invalid');
select ok((select relrowsecurity from pg_class where oid='app_private.provider_identities'::regclass),'registry enforces RLS');
select ok(not has_table_privilege('anon','app_private.provider_identities','SELECT'),'anonymous read denied');
select ok(not has_table_privilege('authenticated','app_private.provider_identities','SELECT'),'client read denied');
select ok(not has_table_privilege('authenticated','app_private.provider_identities','INSERT'),'client linking denied');
select ok(not has_table_privilege('service_role','app_private.provider_identities','UPDATE'),'generic service role cannot mutate registry');
select lives_ok($q$insert into app_private.provider_identities(provider,issuer,subject,account_id,verified_at) values
 ('supabase','http://127.0.0.1:54321/auth/v1','58000000-0000-4000-8000-000000000001','58000000-0000-4000-8000-000000000001',now()),
 ('firebase','https://securetoken.google.com/orient-plus-pharmacy','58000000-0000-4000-8000-000000000001','58000000-0000-4000-8000-000000000002',now())$q$,'identical subject across providers maps independently');
select is((select count(distinct account_id) from app_private.provider_identities where subject='58000000-0000-4000-8000-000000000001'),2::bigint,'UUID-shaped external subject is not native identity');
select throws_ok($q$insert into app_private.provider_identities values ('firebase','https://securetoken.google.com/orient-plus-pharmacy','58000000-0000-4000-8000-000000000001','58000000-0000-4000-8000-000000000001',now(),null)$q$,'23505',null,'same provider key cannot link another account');
select throws_ok($q$insert into app_private.provider_identities values ('firebase','https://securetoken.google.com/orient-plus-pharmacy','another','58000000-0000-4000-8000-000000000002',now(),null)$q$,'23505',null,'one account per provider and issuer');
select throws_ok($q$insert into app_private.provider_identities values ('firebase','https://securetoken.google.com/other','valid','58000000-0000-4000-8000-000000000001',now(),null)$q$,'23514',null,'foreign issuer rejected');
select throws_ok($q$insert into app_private.provider_identities values ('supabase','https://feehndzwsyiqycbyzuix.supabase.co/auth/v1','58000000-0000-4000-8000-000000000002','58000000-0000-4000-8000-000000000001',now(),null)$q$,'23514',null,'native subject must match account');
select throws_ok($q$insert into app_private.provider_identities values ('firebase','https://securetoken.google.com/orient-plus-pharmacy',' invalid','58000000-0000-4000-8000-000000000001',now(),null)$q$,'23514',null,'leading whitespace rejected');
select throws_ok($q$insert into app_private.provider_identities values ('firebase','https://securetoken.google.com/orient-plus-pharmacy',repeat('x',129),'58000000-0000-4000-8000-000000000001',now(),null)$q$,'23514',null,'oversized subject rejected');
select throws_ok($q$insert into app_private.provider_identities values ('firebase','https://securetoken.google.com/orient-plus-pharmacy','unknown','58000000-0000-4000-8000-000000000099',now(),null)$q$,'23503',null,'unknown canonical profile rejected');
select throws_ok($q$update app_private.provider_identities set revoked_at=verified_at-interval '1 second'$q$,'23514',null,'invalid revocation chronology rejected');
select lives_ok($q$update app_private.provider_identities set revoked_at=now() where provider='firebase'$q$,'revocation state retained');
select * from finish();
rollback;
