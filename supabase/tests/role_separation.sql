begin;
create extension if not exists pgtap with schema extensions;
select no_plan();
select id as club from public.gyms limit 1 \gset
select throws_ok(format('insert into public.gym_staff(gym_id,user_id,role) values (%L,%L,%L)',
  :'club','a2000000-0000-4000-8000-000000000001','staff'),'42501',null,'cannot assign an enrolled customer to staff');
-- Reproduce a pre-migration pending membership without altering real records.
alter table public.memberships disable trigger customer_membership;
insert into public.memberships(member_id,gym_id,plan_id)
values ('a1000000-0000-4000-8000-000000000001',:'club','c1000000-0000-4000-8000-000000000001')
returning id as legacy \gset
alter table public.memberships enable trigger customer_membership;
select throws_ok(format('update public.memberships set status=''active'',visits_remaining=1,plan_id=%L where id=%L',
  'c1000000-0000-4000-8000-000000000002',:'legacy'),'42501',null,'legacy staff membership cannot activate');
select throws_ok(format('insert into public.payments(membership_id,provider,amount_centavos,status) values (%L,''paymongo'',85000,''pending'')',
  :'legacy'),'42501',null,'cannot charge staff');
select throws_ok(format('insert into public.check_ins(member_id,gym_id,source,counts_as_visit) values (%L,%L,''manual'',false)',
  'a1000000-0000-4000-8000-000000000001',:'club'),'42501',null,'staff cannot be check-in subjects');
set local role authenticated;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
select throws_ok($$select public.save_member_profile('staff_test',true,true,'v1')$$,'42501',null,'owner cannot onboard');
select is(public.member_dashboard(),null::jsonb,'no customer dashboard for owner');
select ok(not exists(select from public.staff_members() where membership_id=:'legacy'),'owner excluded from customer list');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select throws_ok($$select public.accept_onboarding(true,true,'v1')$$,'42501',null,'staff cannot accept member onboarding');
select throws_ok('select public.start_membership()','42501',null,'staff cannot enroll');
select ok(exists(select from public.staff_members()),'staff can still see customers');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000004';
select throws_ok('select * from public.staff_members()','42501',null,'customer cannot access staff list');
select lives_ok($$select public.save_member_profile('customer_test',true,true,'v1')$$,'customer onboarding works');
select lives_ok('select public.start_membership()','customer enrollment works');
select * from finish();
rollback;
