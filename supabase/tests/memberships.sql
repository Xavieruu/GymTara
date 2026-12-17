begin;
create extension if not exists pgtap with schema extensions;
select plan(40);
select is((select count(*) from pg_class where relnamespace='public'::regnamespace
  and relname in ('membership_plans','memberships','payments') and relrowsecurity),
  3::bigint, 'RLS on every membership table');
select is((select count(*) from public.membership_plans where id::text like 'c1000000-0000-4000-8000-00000000000_'), 4::bigint, 'four seeded plans');
select throws_ok($$update public.membership_plans set price_centavos=-1$$,
  '23514', null, 'no negative prices');
select throws_ok($$update public.membership_plans set visits_included=null where type='per_visit'$$,
  '23514', null, 'passes require a visit count');
select throws_ok($$update public.memberships set plan_id='c1000000-0000-4000-8000-000000000003'
  where member_id='a2000000-0000-4000-8000-000000000001'$$,
  '23503', null, 'cannot assign another gym’s plan');
select throws_ok($$insert into public.memberships (gym_id,member_id)
  select gym_id,member_id from public.memberships limit 1$$,
  '23505', null, 'one membership per member and gym');
select throws_ok($$update public.memberships set visits_remaining=-1 where visits_remaining is not null$$,
  '23514', null, 'no negative balances');
select throws_ok($$update public.memberships set status='expired'$$,
  '23514', null, 'expiry is computed');
select throws_ok($$update public.payments set paid_at=null where status='paid'$$,
  '23514', null, 'paid rows require a timestamp');
select throws_ok($$insert into public.payments (membership_id,provider,provider_ref,amount_centavos)
  select membership_id,provider,provider_ref,amount_centavos from public.payments where provider='paymongo' limit 1$$,
  '23505', null, 'duplicate provider reference blocked');
select throws_ok($$delete from public.memberships where id in (select membership_id from public.payments)$$,
  '23503', null, 'membership deletion cannot erase payments');
select ok(not has_table_privilege('anon', t, 'select, insert, update, delete'), 'anonymous access denied on '||t)
  from unnest(array['public.membership_plans','public.memberships','public.payments']) t;
select ok(not has_table_privilege('authenticated', t, 'insert, update, delete'), 'client writes denied on '||t)
  from unnest(array['public.memberships','public.payments']) t;
update public.membership_plans set is_active=false
  where id='c1000000-0000-4000-8000-000000000002';
select throws_ok($$update public.memberships set valid_until=null, visits_remaining=1
  where id='d1000000-0000-4000-8000-000000000001'$$,
  '23514',null,'monthly memberships cannot store visits');
select throws_ok($$update public.memberships set valid_until='2027-01-31 12:00:00+08'
  where id='d1000000-0000-4000-8000-000000000001'$$,
  '23514',null,'expiry must fall at end of Manila day');
select throws_ok($$update public.memberships set status='active'
  where id='d1000000-0000-4000-8000-000000000003'$$,
  '23514',null,'activation requires an expiry or balance');
select throws_ok($$update public.payments set recorded_by=null where provider='cash'$$,
  '23514',null,'cash needs a recorder');
select throws_ok($$update public.payments set amount_centavos=-1$$,
  '23514',null,'payment cannot be negative');
set local role authenticated;
set local request.jwt.claim.sub='a2000000-0000-4000-8000-000000000001';
select is((select join_code from public.gyms), 'SILOG01', 'member sees joined gym');
select is((select price_centavos from public.membership_plans), 85000, 'only active plans of own gym');
select is((select status from public.memberships), 'active', 'only own membership');
select is((select amount_centavos from public.payments), 85000, 'only own payment');
select throws_ok($$update public.payments set status='paid'$$,'42501',null,'cannot mark payment paid');
select throws_ok($$update public.memberships set status='active'$$,'42501',null,'cannot activate membership');
set local request.jwt.claim.sub='a2000000-0000-4000-8000-000000000003';
select is((select status from public.payments), 'pending', 'pending member sees own pending payment');
select is((select count(*) from public.membership_plans), 1::bigint, 'pending members can shop');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select is((select count(*) from public.memberships), 2::bigint, 'staff sees own gym memberships');
select is((select count(id) from public.payments), 2::bigint, 'staff sees own gym payments');
select throws_ok($$select provider_ref from public.payments$$,'42501',null,'internal provider references hidden');
select is((select count(*) from public.membership_plans), 2::bigint, 'staff sees own inactive plans');
with changed as (update public.membership_plans set price_centavos=0 returning id)
select is(count(*),0::bigint,'staff cannot edit plans') from changed;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000003';
with changed as (update public.membership_plans set price_centavos=100 returning gym_id)
select is(array_agg(distinct gym_id),array['b2000000-0000-4000-8000-000000000002'::uuid], 'owner updates only own plans') from changed;
select throws_ok($$insert into public.membership_plans (gym_id,name,type,price_centavos)
  values ('ae608191-14f5-48c6-ba3e-0caf44a80a0f','Other gym','monthly',100)$$,
  '42501',null,'owner cannot add plans to another gym');
select is((select visits_remaining from public.memberships), 8, 'second owner sees only own gym pass');
select lives_ok($$insert into public.membership_plans (gym_id,name,type,price_centavos)
  values ('b2000000-0000-4000-8000-000000000002','New plan','monthly',100)$$,
  'owner adds plans at own gym');
reset role;
update public.memberships set status='revoked' where member_id='a2000000-0000-4000-8000-000000000001';
set local role authenticated;
set local request.jwt.claim.sub='a2000000-0000-4000-8000-000000000001';
select is((select count(*) from public.membership_plans),0::bigint,'revoked member loses plan access');
select is((select count(id) from public.payments),1::bigint,'revoked member retains payment history');
reset role;
select * from finish();
rollback;
