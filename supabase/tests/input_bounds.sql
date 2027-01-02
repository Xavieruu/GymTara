begin;
create extension if not exists pgtap with schema extensions;
select plan(6);
set local role authenticated;
set local request.jwt.claim.sub='a2000000-0000-4000-8000-000000000001';
select throws_ok($$update public.profiles set full_name=repeat('x',81)$$,'23514',null,'direct oversized name rejected');
select throws_ok($$update public.profiles set phone=E'123\n456'$$,'23514',null,'reject control characters');
select lives_ok($$update public.profiles set full_name=repeat('ñ',80), phone=null$$,'allow Unicode and unset phone');
with changed as (update public.profiles set full_name='Other'
  where id='a2000000-0000-4000-8000-000000000002' returning id)
select is(count(*),0::bigint,'cannot overwrite another member') from changed;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
select throws_ok($$update public.membership_plans set name=repeat('x',81)$$,'23514',null,'owner cannot bypass plan length');
select throws_ok($$update public.membership_plans set name=E'Pass\t10'$$,'23514',null,'reject control characters in catalog');
reset role;
select * from finish();
rollback;
