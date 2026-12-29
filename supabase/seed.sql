-- Local synthetic fixtures only. No user credentials, real patient records or owner bootstrap.
insert into public.organizations(id,name,retail_enabled) values('10000000-0000-4000-8000-000000000001','Orient Plus Synthetic Demo',true);
insert into public.branches(id,organization_id,code,name,retail_enabled) values
 ('20000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','MAIN','Synthetic main branch',true),
 ('20000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000001','NORTH','Synthetic north branch',true);
insert into public.medicines(id,organization_id,sku,name,price_minor,requires_prescription,retail_enabled) values
 ('30000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','DEMO-OTC','Synthetic non-prescription item',15000,false,true),
 ('30000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000001','DEMO-RX','Synthetic prescription item',25000,true,true);
insert into public.inventory_batches(id,organization_id,branch_id,medicine_id,lot,expiry,quantity,unit_cost_minor) values
 ('40000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000001','SYNTH-EARLY',current_date+90,15,10000),
 ('40000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000001','SYNTH-LATE',current_date+180,20,10000);
