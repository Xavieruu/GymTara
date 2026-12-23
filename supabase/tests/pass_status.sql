begin;
create extension if not exists pgtap with schema extensions;
select no_plan();
select 'a1000000-0000-4000-8000-000000000004' as person, id as gym from public.gyms limit 1 \gset
insert into public.memberships(member_id,gym_id,plan_id,status,visits_remaining)
values (:'person',:'gym','c1000000-0000-4000-8000-000000000002','active',1) returning id as target \gset
set local role authenticated;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select is(public.manual_check_in(:'target')->>'status','checked_in','final debit');
select is((select status from public.staff_members() where membership_id=:'target'),'active','staff sees same-day access');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000004';
select is(public.member_dashboard()->>'return_today','true','same-day return allowed at zero balance');
select is(public.member_dashboard()->>'visits','0','no extra balance');
reset role;
update public.memberships set status='revoked' where id=:'target';
set local role authenticated;
select is(public.member_dashboard()->>'return_today','false','revocation overrides today');
reset role;
update public.memberships set status='active' where id=:'target';
update public.check_ins set checked_in_at=date_trunc('day',now(),'Asia/Manila')-interval '2 minutes' where member_id=:'person';
set local role authenticated;
select is(public.member_dashboard()->>'return_today','false','yesterday cannot carry forward');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select is((select status from public.staff_members() where membership_id=:'target'),'expired','staff sees exhausted pass');
select is(public.manual_check_in(:'target')->>'status','no_visits','next day requires top up');
select * from finish();
rollback;
