begin;
create extension if not exists pgtap with schema extensions;
select plan(8);
set local role authenticated;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
insert into public.membership_plans (gym_id,name,type,price_centavos,visits_included,is_active)
  select id, 'Temporary plan', 'per_visit', 1099, 2, false from public.gyms returning id as test_id \gset
select is((select price_centavos from public.membership_plans where id=:'test_id'),1099,'owner creates pass');
select throws_ok($$update public.membership_plans set type='monthly'$$,'42501',null,'plan type is immutable');
select throws_ok($$delete from public.membership_plans where id='c1000000-0000-4000-8000-000000000001'$$,
  '23503',null,'linked plans cannot be deleted');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select is((select is_active from public.membership_plans where id=:'test_id'),false,'staff can see inactive plans');
select throws_ok($$insert into public.membership_plans (gym_id,name,type,price_centavos)
  select id,'Blocked','monthly',100 from public.gyms$$,'42501',null,'staff cannot create plans');
with changed as (delete from public.membership_plans where id=:'test_id' returning id)
select is(count(*),0::bigint,'staff cannot delete plans') from changed;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
with changed as (update public.membership_plans set is_active=true, price_centavos=2222,
  name='Edited',visits_included=3 where id=:'test_id' returning *)
select ok(is_active and price_centavos=2222 and name='Edited' and visits_included=3,'owner can edit and activate') from changed;
with changed as (delete from public.membership_plans where id=:'test_id' returning id)
select is(count(*),1::bigint,'owner can delete unused plans') from changed;
reset role;
select * from finish();
rollback;
