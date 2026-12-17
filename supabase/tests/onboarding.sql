begin;
create extension if not exists pgtap with schema extensions;
select plan(12);
select ok(not has_function_privilege('anon','public.accept_onboarding(boolean,boolean,text)','execute'),'anonymous callers denied');
update public.profiles set age_confirmed_at=null, consent_version=null, consent_at=null
where id in ('a1000000-0000-4000-8000-000000000004','a2000000-0000-4000-8000-000000000001');
update auth.users set email_confirmed_at=null where id='a2000000-0000-4000-8000-000000000001';
set local role authenticated;
select throws_ok($$select public.accept_onboarding(true,true,'v1')$$,'42501',null,'session required');
set local request.jwt.claim.sub='a2000000-0000-4000-8000-000000000001';
select throws_ok($$select public.accept_onboarding(true,true,'v1')$$,'42501',null,'confirmed email required');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000004';
select throws_ok($$select public.accept_onboarding(false,true,'v1')$$,'22023',null,'age required');
select throws_ok($$select public.accept_onboarding(true,null,'v1')$$,'22023',null,'consent required');
select throws_ok($$select public.accept_onboarding(true,true,'old')$$,'22023',null,'reject outdated notice');
select throws_ok($$update public.profiles set consent_version='v1'$$,'42501',null,'protected consent fields');
select lives_ok($$select public.accept_onboarding(true,true,'v1')$$,'accept confirmed user');
select ok((select consent_version='v1' and age_confirmed_at is not null and consent_at is not null
  and not phone_verified from public.profiles),'timestamps saved without phone verification');
create temp table original as select consent_at,age_confirmed_at from public.profiles;
select lives_ok($$select public.accept_onboarding(true,true,'v1')$$,'safe retry');
select results_eq('select consent_at,age_confirmed_at from public.profiles','select * from original','retry preserves timestamps');
reset role;
select ok((select consent_at is null from public.profiles where id='a2000000-0000-4000-8000-000000000001'),'other user unchanged');
select * from finish();
rollback;
