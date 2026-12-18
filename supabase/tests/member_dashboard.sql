begin;
create extension if not exists pgtap with schema extensions;
select no_plan();
select ok(not has_function_privilege('anon','public.attendance_report(text,date,integer)','execute'),'no public reports');
set local role authenticated;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000004';
select public.save_member_profile('desk_test_77',true,true,'v1');
select throws_ok($$select public.attendance_report('day',current_date)$$,'42501',null,'no member reports');
select throws_ok($$select public.member_attendance(gen_random_uuid())$$,'42501',null,'no member lookup');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select throws_ok($$select public.manage_member('create',handle=>'desk_test_77')$$,'42501',null,'only owners manage');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
select throws_ok($$select public.manage_member('create',handle=>'nobody_here_77')$$,'22023',null,'verified existing accounts only');
select public.manage_member('create',handle=>'@Desk_Test_77',display_name=>'Test Member') as target \gset
select is((select status from public.memberships where id=:'target'),'pending','enrollment never activates');
select throws_ok($$select public.manage_member('create',handle=>'desk_test_77')$$,'22023',null,'duplicate blocked');
select public.manage_member('edit',:'target',display_name=>'New Name');
select is((select full_name from public.staff_members() where membership_id=:'target'),'New Name','edit member');
select throws_ok($$select public.manage_member('archive','d1000000-0000-4000-8000-000000000003')$$,'22023',null,'cannot archive while payment pending');
reset role;
insert into public.check_ins(member_id,gym_id,checked_in_at,source,counts_as_visit)
select m.member_id,m.gym_id,t,'manual',false from public.memberships m cross join
  (values('2034-12-31 15:59+00'::timestamptz),('2034-12-31 16:01+00'),('2035-01-01 02:30+00'),('2035-01-07 16:00+00')) v(t)
  where m.id=:'target';
set local role authenticated;
select is(public.attendance_report('day','2035-01-01')->>'total','2','Manila midnight');
select is(public.attendance_report('day','2035-01-01')->>'people','1','distinct people');
select is(public.attendance_report('week','2035-01-03')->>'total','2','Monday to Sunday');
select is(public.attendance_report('month','2035-01-03')->>'total','3','month totals');
select is(public.attendance_report('year','2035-01-01')->'buckets'->>'1','3','year chart uses months');
select is(public.attendance_report('day','2035-01-01')->'entries'->0->>'membership_id',:'target','report links the correct user');
select throws_ok($$select public.attendance_report('hour','2035-01-01')$$,'22023',null,'period validation');
select public.manage_member('archive',:'target');
select is((select status from public.memberships where id=:'target'),'revoked','archive prevents entry');
select is(public.member_attendance(:'target')->>'total','4','history retained');
select is(public.member_attendance(:'target')->>'days','3','unique visit days');
select public.manage_member('restore',:'target');
select is((select status from public.memberships where id=:'target'),'pending','restores prior status only');
select is((select count(*) from public.audit_log where target_member_id='a1000000-0000-4000-8000-000000000004'
  and action in ('member_create','member_edit','member_archive','member_restore')),4::bigint,'all changes audited');
reset role;
insert into public.check_ins(member_id,gym_id,checked_in_at,source,counts_as_visit)
select m.member_id,m.gym_id,'2036-01-02 00:00+00'::timestamptz+n*interval '1 hour','manual',false
from public.memberships m cross join generate_series(0,13) n where m.id=:'target';
set local role authenticated;
select is(public.attendance_report('day','2036-01-02',1)->>'total','14','total spans all pages');
select is(jsonb_array_length(public.attendance_report('day','2036-01-02',1)->'entries'),2,'remaining daily rows');
select is(jsonb_array_length(public.member_attendance(:'target',1)->'entries'),6,'remaining lifetime rows');
select is(public.attendance_report('day','2036-01-02')->'buckets'->>'8','1','Manila hourly buckets');
select * from finish();
rollback;
