begin;
create extension if not exists pgtap with schema extensions;
select no_plan();
update public.membership_plans set is_active=true,price_centavos=80000,visits_included=10
where id='c1000000-0000-4000-8000-000000000004';
update public.membership_plans set is_active=true where id='c1000000-0000-4000-8000-000000000001';
update public.memberships set valid_until='2032-01-31 23:59:59+08' where id='d1000000-0000-4000-8000-000000000001';
select ok(not has_function_privilege('anon','public.record_cash(uuid,text)','execute'),'anonymous denied');
set local role authenticated;
set local request.jwt.claim.sub='a2000000-0000-4000-8000-000000000002';
select throws_ok('select * from public.staff_members()', '42501',null,'member cannot list others');
select throws_ok($$select public.get_member_detail('d1000000-0000-4000-8000-000000000002')$$,'42501',null,'member cannot request staff detail');
select throws_ok($$select public.record_cash('d1000000-0000-4000-8000-000000000002','bad')$$,'42501',null,'member cannot activate');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select is((select count(*) from public.staff_members() where full_name='Enzo Lim'),1::bigint,'staff directory');
select is((public.get_member_detail('d1000000-0000-4000-8000-000000000003')->>'quote'),null,'online payment in progress');
select throws_ok($$select public.record_cash('d1000000-0000-4000-8000-000000000003','bad')$$,'22023',null,'pending payment blocked');
select public.get_member_detail('d1000000-0000-4000-8000-000000000002')->>'quote' as pass_quote \gset
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
select public.get_member_detail('d1000000-0000-4000-8000-000000000002')->>'quote' as other_quote \gset
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select public.record_cash('d1000000-0000-4000-8000-000000000002',:'pass_quote') as receipt \gset
select is(public.record_cash('d1000000-0000-4000-8000-000000000002',:'pass_quote'),:'receipt'::uuid,'retry returns same receipt');
select is((select visits_remaining from public.memberships where id='d1000000-0000-4000-8000-000000000002'),18,'early pass top-up only once');
select public.record_cash('d1000000-0000-4000-8000-000000000001',public.get_member_detail('d1000000-0000-4000-8000-000000000001')->>'quote');
select is((select valid_until from public.memberships where id='d1000000-0000-4000-8000-000000000001'),'2032-02-29 23:59:59+08'::timestamptz,'stacks through leap month');
reset role;
select ok(exists(select from public.payments where id=:'receipt' and amount_centavos=80000 and recorded_by=auth.uid() and provider='cash' and status='paid'),'server price and actor');
select is((select count(*) from public.audit_log where actor_id=auth.uid() and created_at=now() and action='cash_payment'),2::bigint,'one audit per payment');
select ok(exists(select from public.audit_log where actor_id=auth.uid() and action='view_member_detail' and created_at=now()),'audit detail read');
update public.payments set status='cancelled' where id='e1000000-0000-4000-8000-000000000003';
update public.membership_plans set is_active=true,visits_included=5 where id='c1000000-0000-4000-8000-000000000002';
set local role authenticated;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
select public.get_member_detail('d1000000-0000-4000-8000-000000000003')->>'quote' as old_quote \gset
update public.membership_plans set price_centavos=price_centavos+1 where id='c1000000-0000-4000-8000-000000000002';
select throws_ok(format('select public.record_cash(%L,%L)','d1000000-0000-4000-8000-000000000003',:'old_quote'),'22023',null,'stale amount rejected');
select public.record_cash('d1000000-0000-4000-8000-000000000003',public.get_member_detail('d1000000-0000-4000-8000-000000000003')->>'quote');
select ok((select status='active' and visits_remaining=5 from public.memberships where id='d1000000-0000-4000-8000-000000000003'),'owner activates pending pass');
update public.membership_plans set is_active=false where id='c1000000-0000-4000-8000-000000000002';
select is(public.get_member_detail('d1000000-0000-4000-8000-000000000003')->>'quote',null,'inactive plan blocked');
reset role;
update public.memberships set status='revoked' where id='d1000000-0000-4000-8000-000000000001';
set local role authenticated;
select is(public.get_member_detail('d1000000-0000-4000-8000-000000000001')->>'quote',null,'revoked membership blocked');
set local request.jwt.claim.sub='a2000000-0000-4000-8000-000000000002';
select is(public.member_dashboard()->>'code','D1000002','distinguish demo codes');
select is(public.member_dashboard()->'payments'->0->>'receipt',upper(right(:'receipt',8)),'cash receipt visible on mobile');
select is(jsonb_array_length(public.member_dashboard()->'payments'),2,'only own payment history');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
select throws_ok(format('select public.record_cash(%L,%L)','d1000000-0000-4000-8000-000000000002',:'other_quote'),
  '22023',null,'second cashier cannot apply the original top-up twice');
reset role;
update public.memberships set status='active',valid_until='2020-01-31 23:59:59+08'
  where id='d1000000-0000-4000-8000-000000000001';
set local role authenticated;
select public.record_cash('d1000000-0000-4000-8000-000000000001',public.get_member_detail('d1000000-0000-4000-8000-000000000001')->>'quote');
select is((select valid_until at time zone 'Asia/Manila' from public.memberships
  where id='d1000000-0000-4000-8000-000000000001'),
  ((now() at time zone 'Asia/Manila')::date + interval '1 month')::date + time '23:59:59',
  'lapsed monthly access restarts today and expires at Manila end of day');
select * from finish();
rollback;
