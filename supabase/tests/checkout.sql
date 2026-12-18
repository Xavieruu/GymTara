begin;
create extension if not exists pgtap with schema extensions;
select no_plan();
select ok(not has_function_privilege('authenticated','public.reserve_checkout(uuid,uuid)','execute'),'clients cannot reserve for other users');
select ok(not has_function_privilege('anon','public.set_checkout_result(uuid,text,text)','execute'),'anonymous cannot attach sessions');
select ok(not has_function_privilege('authenticated','public.set_checkout_result(uuid,text,text)','execute'),'clients cannot inject a redirect');
select ok(not has_column_privilege('authenticated','public.payments','checkout_url','select'),'checkout links are server only');
update public.membership_plans set is_active=true,price_centavos=35000,visits_included=5
  where id='c1000000-0000-4000-8000-000000000002';
set local role authenticated;
set local request.jwt.claim.sub='a2000000-0000-4000-8000-000000000003';
select public.accept_onboarding(true,true,'v1');
set local role service_role;
select throws_ok($$select public.reserve_checkout(auth.uid(),'c1000000-0000-4000-8000-000000000002')$$,'22023',null,'existing online payment blocks new session');
reset role;
update public.payments set status='cancelled' where id='e1000000-0000-4000-8000-000000000003';
set local role service_role;
select throws_ok($$select public.reserve_checkout(auth.uid(),'c1000000-0000-4000-8000-000000000001')$$,'22023',null,'must match the selected plan');
select public.reserve_checkout(auth.uid(),'c1000000-0000-4000-8000-000000000002')->>'id' as first_id \gset
select is((select amount_centavos from public.payments where id=:'first_id'),35000,'price comes from plan');
select throws_ok($$select public.reserve_checkout(auth.uid(),'c1000000-0000-4000-8000-000000000002')$$,'22023',null,'double tap while starting blocked');
select public.set_checkout_result(:'first_id',null,null);
select is((select status from public.payments where id=:'first_id'),'failed','creation failure releases the lock');
select public.reserve_checkout(auth.uid(),'c1000000-0000-4000-8000-000000000002')->>'id' as abandoned_id \gset
update public.payments set checkout_started_at=now()-interval '3 minutes' where id=:'abandoned_id';
select public.reserve_checkout(auth.uid(),'c1000000-0000-4000-8000-000000000002')->>'id' as next_id \gset
select is((select status from public.payments where id=:'abandoned_id'),'failed','retry reclaims interrupted creation');
select throws_ok(format('select public.set_checkout_result(%L,%L,%L)',:'abandoned_id','cs_late','https://checkout.paymongo.com/cs_late'),
  '22023',null,'old worker cannot publish a second link');
select public.set_checkout_result(:'next_id','cs_sample','https://checkout.paymongo.com/cs_sample#test');
select is(public.reserve_checkout(auth.uid(),'c1000000-0000-4000-8000-000000000002')->>'checkout_url',
 'https://checkout.paymongo.com/cs_sample#test','resume same URL');
select is((select count(*) from public.payments where membership_id='d1000000-0000-4000-8000-000000000003' and status='pending'),1::bigint,'only one pending payment');
select ok((select status='pending' and provider_ref='cs_sample' and checkout_visits=5 from public.payments where id=:'next_id'),'immutable purchase terms and pending state');
select ok((select status='pending' and visits_remaining is null from public.memberships where member_id=auth.uid()),'checkout never grants access');
select throws_ok(format('select public.set_checkout_result(%L,null,null)',:'next_id'),'22023',null,'late failure cannot release a completed checkout');
select * from finish();
rollback;
