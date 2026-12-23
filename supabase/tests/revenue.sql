begin;
create extension if not exists pgtap with schema extensions;
select no_plan();
update public.payments set paid_at='2030-12-31 15:59:59Z' where id='e1000000-0000-4000-8000-000000000001';
update public.payments set paid_at='2030-12-31 16:00:00Z' where id='e1000000-0000-4000-8000-000000000002';
insert into private.closed_account_totals values
 ('2031-01-01','payment/paymongo/paid',2,10001),
 ('2031-01-01','payment/paymongo/failed',1,200),
 ('2031-01-01','audit',4,0);
select ok(not has_function_privilege('anon','public.sandbox_revenue(integer)','execute'),'anonymous denied');
set local role authenticated;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select throws_ok('select * from public.sandbox_revenue(2031)','42501',null,'staff denied');
set local request.jwt.claim.sub='a2000000-0000-4000-8000-000000000001';
select throws_ok('select * from gym_reports.revenue(2031)','42501',null,'member denied via inner function');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
select throws_ok('select * from public.sandbox_revenue(null)','22023',null,'invalid year');
select results_eq('select * from public.sandbox_revenue(2030)', $$select 12,'cash',1::bigint,85000::bigint$$,'December cash');
select results_eq('select * from public.sandbox_revenue(2031)', $$select 1,'paymongo',3::bigint,90001::bigint$$,'Manila January includes only paid totals and closed accounts');
select is_empty('select * from public.sandbox_revenue(2032)','empty year');
select * from finish();
rollback;
