begin;
create extension if not exists pgtap with schema extensions;
set local search_path=public,extensions;
select plan(41);
-- Synthetic identity fixtures for clean local seed only. Never run against hosted database.
insert into auth.users(id,email) values
 ('50000000-0000-4000-8000-000000000001','owner@example.invalid'),
 ('50000000-0000-4000-8000-000000000002','approver@example.invalid'),
 ('50000000-0000-4000-8000-000000000003','inventory@example.invalid'),
 ('50000000-0000-4000-8000-000000000004','customer@example.invalid'),
 ('50000000-0000-4000-8000-000000000005','stranger@example.invalid');
insert into public.memberships(organization_id,user_id) select '10000000-0000-4000-8000-000000000001',id from public.profiles where id in ('50000000-0000-4000-8000-000000000001','50000000-0000-4000-8000-000000000002','50000000-0000-4000-8000-000000000003');
insert into public.user_role_assignments(organization_id,user_id,role_code,branch_id) values
 ('10000000-0000-4000-8000-000000000001','50000000-0000-4000-8000-000000000001','owner',null),
 ('10000000-0000-4000-8000-000000000001','50000000-0000-4000-8000-000000000002','super_admin',null),
 ('10000000-0000-4000-8000-000000000001','50000000-0000-4000-8000-000000000003','inventory_manager','20000000-0000-4000-8000-000000000002');
insert into public.customer_addresses(id,user_id,address) values('60000000-0000-4000-8000-000000000001','50000000-0000-4000-8000-000000000004','Synthetic address');
set local role authenticated;
do $$ begin perform set_config('request.jwt.claim.sub','50000000-0000-4000-8000-000000000005',true);end $$;
select is((select count(*) from public.inventory_batches),0::bigint,'stranger has no inventory access');
select is((select count(*) from public.customer_addresses),0::bigint,'stranger cannot read customer address');
select throws_ok($q$select public.reserve_stock('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000001',1,'70000000-0000-4000-8000-000000000001')$q$,'42501',null,'unauthorized reserve denied');
do $$ begin perform set_config('request.jwt.claim.sub','50000000-0000-4000-8000-000000000003',true);end $$;
select is((select count(*) from public.inventory_batches),0::bigint,'north role cannot read main stock');
select throws_ok($q$select public.assign_branch_role('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','50000000-0000-4000-8000-000000000003','owner')$q$,'42501',null,'self elevation denied');
do $$ begin perform set_config('request.jwt.claim.sub','50000000-0000-4000-8000-000000000001',true);end $$;
select is(app_private.allowed('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','clinical.review'),false,'owner does not bypass clinical authorization');
select throws_ok($q$update public.inventory_batches set quantity=999$q$,'42501',null,'direct inventory update denied');
select lives_ok($q$select public.reserve_stock('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000001',16,'70000000-0000-4000-8000-000000000002')$q$,'FEFO reservation succeeds');
select is((select reserved from public.inventory_batches where lot='SYNTH-EARLY'),15::bigint,'earliest lot first');
select is((select reserved from public.inventory_batches where lot='SYNTH-LATE'),1::bigint,'remainder in later lot');
select lives_ok($q$select public.reserve_stock('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000001',16,'70000000-0000-4000-8000-000000000002')$q$,'identical retry accepted');
select is((select sum(reserved)::bigint from public.inventory_batches),16::bigint,'retry does not double reserve');
select throws_ok($q$select public.reserve_stock('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000001',20,'70000000-0000-4000-8000-000000000003')$q$,'P0001',null,'oversell rejected');
select lives_ok($q$select public.release_stock('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001',(select id from public.stock_reservations where quantity=16),'70000000-0000-4000-8000-000000000004')$q$,'release reservation');
select is((select sum(reserved)::bigint from public.inventory_batches),0::bigint,'release restores free stock');
select lives_ok($q$select public.create_transfer('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000002','[{"batch_id":"40000000-0000-4000-8000-000000000001","quantity":2},{"batch_id":"40000000-0000-4000-8000-000000000002","quantity":3}]','70000000-0000-4000-8000-000000000005')$q$,'multi-line transfer created');
select throws_ok($q$select public.approve_transfer('10000000-0000-4000-8000-000000000001',(select id from public.stock_transfers),'70000000-0000-4000-8000-000000000006')$q$,'P0001',null,'creator cannot approve');
do $$ begin perform set_config('request.jwt.claim.sub','50000000-0000-4000-8000-000000000002',true);end $$;
select lives_ok($q$select public.approve_transfer('10000000-0000-4000-8000-000000000001',(select id from public.stock_transfers),'70000000-0000-4000-8000-000000000007')$q$,'separate approver succeeds');
select lives_ok($q$select public.dispatch_transfer('10000000-0000-4000-8000-000000000001',(select id from public.stock_transfers),'70000000-0000-4000-8000-000000000008')$q$,'dispatch succeeds');
select is((select sum(quantity)::bigint from public.inventory_batches),30::bigint,'five in transit, not received');
select lives_ok($q$select public.receive_transfer_item('10000000-0000-4000-8000-000000000001',(select id from public.stock_transfers),(select id from public.stock_transfer_items where quantity=2),1,'70000000-0000-4000-8000-000000000009')$q$,'partial receipt succeeds');
select is((select sum(quantity)::bigint from public.inventory_batches),31::bigint,'source plus destination quantity increases only one');
do $$ begin perform set_config('request.jwt.claim.sub','50000000-0000-4000-8000-000000000004',true);end $$;
select lives_ok($q$select public.create_order('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','60000000-0000-4000-8000-000000000001','[{"medicine_id":"30000000-0000-4000-8000-000000000002","quantity":1}]','70000000-0000-4000-8000-000000000010')$q$,'Rx order captured without approval');
select is((select status from public.orders),'pending_verification','Rx order blocked');
select lives_ok($q$select public.create_order('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','60000000-0000-4000-8000-000000000001','[{"medicine_id":"30000000-0000-4000-8000-000000000001","quantity":2}]','70000000-0000-4000-8000-000000000011')$q$,'non-Rx order reserves stock');
select is((select total_minor from public.orders where status='confirmed'),30000::bigint,'server authoritative price');
select lives_ok($q$select public.cancel_order('10000000-0000-4000-8000-000000000001',(select id from public.orders where status='confirmed'),'70000000-0000-4000-8000-000000000012')$q$,'customer cancels own confirmed order');
select is((select count(*) from public.orders where status='cancelled'),1::bigint,'cancelled order recorded');
do $$ begin perform set_config('request.jwt.claim.sub','50000000-0000-4000-8000-000000000005',true);end $$;
select is((select count(*) from public.orders),0::bigint,'stranger cannot read orders');
select throws_ok($q$select public.create_order('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','60000000-0000-4000-8000-000000000001','[{"medicine_id":"30000000-0000-4000-8000-000000000001","quantity":1}]','70000000-0000-4000-8000-000000000013')$q$,'42501',null,'foreign customer address denied');
do $$ begin perform set_config('request.jwt.claim.sub','50000000-0000-4000-8000-000000000002',true);end $$;
select is((select sum(reserved)::bigint from public.inventory_batches),0::bigint,'order cancellation releases reservation');
select lives_ok($q$select public.receive_transfer_item('10000000-0000-4000-8000-000000000001',(select id from public.stock_transfers),(select id from public.stock_transfer_items where quantity=2),1,'70000000-0000-4000-8000-000000000009')$q$,'receipt retry accepted');
select is((select sum(quantity)::bigint from public.inventory_batches),31::bigint,'receipt retry does not duplicate stock');
select throws_ok($q$select public.receive_transfer_item('10000000-0000-4000-8000-000000000001',(select id from public.stock_transfers),(select id from public.stock_transfer_items where quantity=2),2,'70000000-0000-4000-8000-000000000014')$q$,'P0001',null,'over-receiving denied');
select lives_ok($q$select public.create_cash_sale('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','[{"medicine_id":"30000000-0000-4000-8000-000000000001","quantity":1}]','70000000-0000-4000-8000-000000000015')$q$,'server cash sale');
select is((select total_minor from public.sales),15000::bigint,'sale price server-side');
select throws_ok($q$select public.create_cash_sale('10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','[{"medicine_id":"30000000-0000-4000-8000-000000000002","quantity":1}]','70000000-0000-4000-8000-000000000016')$q$,'P0001',null,'Rx blocked in POS');
select lives_ok($q$select public.refund_cash_sale('10000000-0000-4000-8000-000000000001',(select id from public.sales),'Synthetic refund','70000000-0000-4000-8000-000000000017')$q$,'full reversal recorded');
select is((select amount_minor from public.refunds),15000::bigint,'refund amount bound to original');
select is((select sum(quantity)::bigint from public.inventory_batches),30::bigint,'refund never increases sellable stock');
select throws_ok($q$delete from public.audit_logs$q$,'42501',null,'audit mutation denied');

select * from finish();
rollback;
