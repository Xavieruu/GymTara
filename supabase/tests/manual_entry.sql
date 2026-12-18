begin;
create extension if not exists pgtap with schema extensions;
select no_plan();
select ok(not has_function_privilege('anon','public.manual_check_in(uuid)','execute'),'no anonymous entry');
select ok(not has_function_privilege('authenticated','private.record_entry(uuid,uuid,uuid,text)','execute'),'no direct entry');
select 'a1000000-0000-4000-8000-000000000004' as person, id as gym from public.gyms limit 1 \gset
insert into public.memberships(member_id,gym_id,plan_id)
values (:'person',:'gym','c1000000-0000-4000-8000-000000000002') returning id as target \gset
set local role authenticated;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000004';
select throws_ok('select public.manual_check_in('''||:'target'||''')','42501',null,'no self admission');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select throws_ok('select public.manual_check_in(gen_random_uuid())','42501',null,'unknown membership denied');
select is(public.manual_check_in(:'target')->>'status','pending','no payment bypass');
reset role;
update public.memberships set status='active',visits_remaining=1 where id=:'target';
set local role authenticated;
select is(public.manual_check_in(:'target')->>'status','checked_in','staff can check in');
select is(public.manual_check_in(:'target')->>'status','duplicate','prevent repeated clicks');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
select public.register_nfc_tag('Backup test') as payload \gset
reset role;
set local role service_role;
select is(public.perform_check_in(:'person',:'gym',split_part(:'payload',':',4)::uuid,
  encode(sha256(convert_to(split_part(:'payload',':',5),'UTF8')),'hex'),'nfc')->>'status','duplicate','tap shares debounce');
reset role;
select is((select count(*) from public.check_ins where member_id=:'person' and source='manual' and tag_id is null and counts_as_visit),1::bigint,'one manual debit');
select is((select visits_remaining from public.memberships where id=:'target'),0,'last visit deducted');
select is((select count(*) from public.audit_log where target_member_id=:'person' and actor_id='a1000000-0000-4000-8000-000000000002' and action='manual_check_in'),1::bigint,'only saved entry audited');
update public.check_ins set checked_in_at=date_trunc('day',now(),'Asia/Manila') where member_id=:'person';
set local role authenticated;
select is(public.manual_check_in(:'target')->>'status',
 case when now()-date_trunc('day',now(),'Asia/Manila')<interval '60 seconds' then 'duplicate' else 'return_visit' end,'owner allows same day return');
reset role;
update public.memberships set status='revoked' where id=:'target';
set local role authenticated;
select is(public.manual_check_in(:'target')->>'status','revoked','revoked denied even after visit');
select * from finish();
rollback;
