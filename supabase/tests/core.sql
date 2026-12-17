-- Run after local seed. Changes roll back, including simulated role actions.
begin;
create extension if not exists pgtap with schema extensions;
select plan(17);
select is((select count(*) from public.gyms where join_code in ('SILOG01','ALON02')), 2::bigint, 'two demo gyms');
select is((select count(*) from public.profiles where id::text like 'a1000000-0000-4000-8000-00000000000_'), 4::bigint, 'four demo profiles');
select is((select count(*) from pg_class where relnamespace = 'public'::regnamespace
  and relname in ('gyms','gym_staff','profiles') and relrowsecurity), 3::bigint, 'all tables have RLS');
select ok(not has_table_privilege('anon','public.profiles','select'), 'no anonymous profiles');
select ok(not has_table_privilege('authenticated','public.gym_staff','insert, update, delete'), 'roles protected');
select ok(not has_table_privilege('authenticated','public.gyms','insert, delete'), 'no client gym creation or deletion');
update public.profiles set phone_verified=true, phone='test' where id='a1000000-0000-4000-8000-000000000004';
set local role authenticated;
set local request.jwt.claim.sub = 'a1000000-0000-4000-8000-000000000004';
select is((select count(*) from public.profiles), 1::bigint, 'member sees own profile only');
select is((select count(*) from public.gyms), 0::bigint, 'unjoined member sees no gym');
select is((select count(*) from public.gym_staff), 0::bigint, 'member has no roles');
select throws_ok($$update public.profiles set phone_verified=false$$,'42501',null,'cannot self-verify');
select throws_ok($$update public.profiles set phone='new'$$,'42501',null,'verified phone protected');
select lives_ok($$update public.profiles set full_name='Edited'$$,'name editable');
set local request.jwt.claim.sub = 'a1000000-0000-4000-8000-000000000002';
select is((select join_code from public.gyms), 'SILOG01', 'staff sees only assigned gym');
select is((select count(*) from public.gym_staff), 1::bigint, 'staff sees only own role');
with changed as (update public.gyms set name='Bad' returning id)
select is(count(*), 0::bigint, 'staff cannot edit gyms') from changed;
set local request.jwt.claim.sub = 'a1000000-0000-4000-8000-000000000001';
with changed as (update public.gyms set name='Edited' returning join_code)
select is(array_agg(join_code), array['SILOG01'], 'owner edits only assigned gym') from changed;
select is((select count(*) from public.profiles), 1::bigint, 'owner cannot browse member details');
reset role;
select * from finish();
rollback;
