begin;
create extension if not exists pgtap with schema extensions;
set local search_path=public,extensions;
select plan(22);

insert into auth.users(id,email) values
 ('59000000-0000-4000-8000-000000000001','native@example.invalid');
select is((select id from public.profiles where id='59000000-0000-4000-8000-000000000001'),
 '59000000-0000-4000-8000-000000000001'::uuid,'native signup retains its profile ID');
select is((select native_user_id from app_private.native_account_bindings where account_id='59000000-0000-4000-8000-000000000001'),
 '59000000-0000-4000-8000-000000000001'::uuid,'native signup records lineage');
select ok(not exists(select 1 from pg_constraint where conrelid='public.profiles'::regclass and confrelid='auth.users'::regclass),'canonical profile no longer requires native auth row');
select ok((select relrowsecurity from pg_class where oid='app_private.native_account_bindings'::regclass),'lineage RLS enabled');
select ok(not has_table_privilege('authenticated','app_private.native_account_bindings','INSERT'),'client cannot create native lineage');
select ok(not has_table_privilege('service_role','app_private.native_account_bindings','UPDATE'),'generic service cannot change native lineage');
select ok(not has_function_privilege('authenticated','app_private.lookup_verified_identity(text,text,text,text)','EXECUTE'),'client cannot invoke lookup');
select ok(not has_function_privilege('service_role','app_private.lookup_verified_identity(text,text,text,text)','EXECUTE'),'generic service cannot invoke lookup');
select throws_ok($q$delete from auth.users where id='59000000-0000-4000-8000-000000000001'$q$,'23503',null,'native deletion protection preserved');

select lives_ok($q$insert into public.profiles(id) values ('59000000-0000-4000-8000-000000000002')$q$,'independent canonical profile supported');
select is((select count(*) from auth.users where id='59000000-0000-4000-8000-000000000002'),0::bigint,'no fake auth user');
select throws_ok($q$insert into auth.users(id,email) values ('59000000-0000-4000-8000-000000000002','collision@example.invalid')$q$,'23505',null,'native signup cannot silently attach to existing independent profile');
select is((select count(*) from auth.users where id='59000000-0000-4000-8000-000000000002'),0::bigint,'colliding native insert rolled back');

insert into app_private.provider_identities(provider,issuer,subject,account_id,verified_at) values
 ('firebase','https://securetoken.google.com/orient-plus-pharmacy','59000000-0000-4000-8000-000000000001','59000000-0000-4000-8000-000000000002',now());
select is(app_private.lookup_verified_identity('supabase','http://127.0.0.1:54321/auth/v1','59000000-0000-4000-8000-000000000001','http://127.0.0.1:54321/auth/v1'),
 '59000000-0000-4000-8000-000000000001'::uuid,'verified native lookup preserves account ID');
select is(app_private.lookup_verified_identity('firebase','https://securetoken.google.com/orient-plus-pharmacy','59000000-0000-4000-8000-000000000001','https://securetoken.google.com/orient-plus-pharmacy'),
 '59000000-0000-4000-8000-000000000002'::uuid,'UUID-shaped Firebase subject maps independently');
select is(app_private.lookup_verified_identity('supabase','http://127.0.0.1:54321/auth/v1','59000000-0000-4000-8000-000000000002','http://127.0.0.1:54321/auth/v1'),null::uuid,'unbound canonical profile not native');
select is(app_private.lookup_verified_identity('supabase','https://feehndzwsyiqycbyzuix.supabase.co/auth/v1','59000000-0000-4000-8000-000000000001','http://127.0.0.1:54321/auth/v1'),null::uuid,'wrong deployment issuer denied');
select is(app_private.lookup_verified_identity('firebase','https://securetoken.google.com/orient-plus-pharmacy','unmapped-opaque','https://securetoken.google.com/orient-plus-pharmacy'),null::uuid,'unknown opaque UID denied');
select is(app_private.lookup_verified_identity('supabase','http://127.0.0.1:54321/auth/v1','opaque','http://127.0.0.1:54321/auth/v1'),null::uuid,'opaque native subject safely denied');
update auth.users set banned_until=now()+interval '1 day' where id='59000000-0000-4000-8000-000000000001';
select is(app_private.lookup_verified_identity('supabase','http://127.0.0.1:54321/auth/v1','59000000-0000-4000-8000-000000000001','http://127.0.0.1:54321/auth/v1'),null::uuid,'banned native identity denied by private lookup');
update app_private.provider_identities set revoked_at=now() where provider='firebase' and account_id='59000000-0000-4000-8000-000000000002';
select is(app_private.lookup_verified_identity('firebase','https://securetoken.google.com/orient-plus-pharmacy','59000000-0000-4000-8000-000000000001','https://securetoken.google.com/orient-plus-pharmacy'),null::uuid,'revoked Firebase mapping denied by private lookup');
select is((select count(*) from public.user_role_assignments where user_id='59000000-0000-4000-8000-000000000002'),0::bigint,'no implicit staff role on independent profile');
select * from finish();
rollback;
