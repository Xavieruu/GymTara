begin;
create extension if not exists pgtap with schema extensions;
select plan(2);
update public.membership_plans set is_active=true where id='c1000000-0000-4000-8000-000000000002';
update public.payments set status='cancelled' where id='e1000000-0000-4000-8000-000000000003';
set local role authenticated;
set local request.jwt.claim.sub='a2000000-0000-4000-8000-000000000003';
select public.accept_onboarding(true,true,'v1');
set local role service_role;
do $$
declare payment uuid;
begin
  for attempt in 1..5 loop
    payment := (public.reserve_checkout(auth.uid(),'c1000000-0000-4000-8000-000000000002')->>'id')::uuid;
    perform public.set_checkout_result(payment,null,null);
  end loop;
end $$;
select throws_ok($$select public.reserve_checkout(auth.uid(),'c1000000-0000-4000-8000-000000000002')$$,
  'PT429',null,'repeated provider failure cannot open unlimited sessions');
update public.payments set checkout_started_at=now()-interval '61 seconds'
  where membership_id='d1000000-0000-4000-8000-000000000003';
select lives_ok($$select public.reserve_checkout(auth.uid(),'c1000000-0000-4000-8000-000000000002')$$,
  'allow checkout again after the window');
select * from finish();
rollback;
