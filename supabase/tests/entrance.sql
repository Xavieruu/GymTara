begin;
create extension if not exists pgtap with schema extensions;
select no_plan();
select ok(not has_function_privilege('anon','public.register_nfc_tag(text)','execute'),'anonymous cannot register tags');
select ok(not has_function_privilege('authenticated','public.perform_check_in(uuid,uuid,uuid,text,text)','execute'),'clients cannot choose member or pass a digest');
set local role authenticated;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select throws_ok($$select public.register_nfc_tag('Staff')$$,'42501',null,'staff cannot register');
select throws_ok($$select public.deactivate_nfc_tag(gen_random_uuid())$$,'42501',null,'staff cannot retire');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
select throws_ok($$select public.register_nfc_tag(' ')$$,'22023',null,'needs label');
select public.register_nfc_tag('Test entrance') as payload \gset
reset role;
select split_part(:'payload',':',3) as gym,split_part(:'payload',':',4) as tag,
  encode(sha256(convert_to(split_part(:'payload',':',5),'UTF8')),'hex') as digest \gset
select ok((select token_hash=:'digest' and is_active from public.nfc_tags where id=:'tag'),'one-time token stored as digest');
-- Dedicated fixture without prior visits. All changes roll back.
insert into public.memberships(member_id,gym_id,plan_id)
values ('a1000000-0000-4000-8000-000000000004',:'gym','c1000000-0000-4000-8000-000000000002');
select 'a1000000-0000-4000-8000-000000000004' as person \gset
set local role service_role;
select is(public.perform_check_in(:'person',:'gym',:'tag',repeat('0',64),'nfc')->>'status','invalid_tag','bad token');
select is(public.perform_check_in(:'person',gen_random_uuid(),:'tag',:'digest','nfc')->>'status','invalid_tag','wrong gym');
select is(public.perform_check_in(:'person',:'gym',:'tag',:'digest','manual')->>'status','invalid_tag','cannot impersonate a staff entry');
select is(public.perform_check_in(:'person',:'gym',:'tag',:'digest','nfc')->>'status','pending','payment required');
select is(public.perform_check_in(gen_random_uuid(),:'gym',:'tag',:'digest','nfc')->>'status','not_enrolled','membership required');
update public.memberships set status='revoked' where member_id=:'person';
select is(public.perform_check_in(:'person',:'gym',:'tag',:'digest','nfc')->>'status','revoked','revoked');
update public.memberships set status='active',plan_id='c1000000-0000-4000-8000-000000000001',
  valid_until='2020-01-01 23:59:59+08' where member_id=:'person';
select is(public.perform_check_in(:'person',:'gym',:'tag',:'digest','nfc')->>'status','expired','expired');
update public.memberships set plan_id='c1000000-0000-4000-8000-000000000002',valid_until=null,visits_remaining=0 where member_id=:'person';
select is(public.perform_check_in(:'person',:'gym',:'tag',:'digest','nfc')->>'status','no_visits','empty pass');
select is((select count(*) from public.check_ins where member_id=:'person'),0::bigint,'no attendance on denial');
update public.memberships set visits_remaining=1 where member_id=:'person';
select public.perform_check_in(:'person',:'gym',:'tag',:'digest','nfc') as result \gset
select is(:'result'::jsonb->>'status','checked_in','last visit accepted');
select is((select visits_remaining from public.memberships where member_id=:'person'),0,'one visit deducted');
select is(public.perform_check_in(:'person',:'gym',:'tag',:'digest','qr')->>'id',:'result'::jsonb->>'id','double read returns original even after last visit');
select is((select count(*) from public.check_ins where member_id=:'person'),1::bigint,'only one tap');
reset role;
-- Move the first visit to Manila midnight to model a later return.
update public.check_ins set checked_in_at=date_trunc('day',now(),'Asia/Manila') where member_id=:'person';
set local role service_role;
select is(public.perform_check_in(:'person',:'gym',:'tag',:'digest','nfc')->>'status',
  case when now()-date_trunc('day',now(),'Asia/Manila')<interval '60 seconds' then 'duplicate' else 'return_visit' end,'same day re-entry after last visit');
select is((select count(*) from public.check_ins where member_id=:'person' and counts_as_visit),1::bigint,'no second debit');
update public.memberships set valid_until='2099-01-31 23:59:59+08' where member_id='a2000000-0000-4000-8000-000000000001';
select is(public.perform_check_in('a2000000-0000-4000-8000-000000000001',:'gym',:'tag',:'digest','nfc')->>'counts_as_visit','false','unlimited plan never debited');
set local role authenticated;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
select ok(exists(select from public.recent_attendance() where id=(:'result'::jsonb->>'id')::uuid and display_name='Jules Ramos'),'staff feed identifies member');
-- QR can start a visit too. A subsequent NFC read must preserve the QR receipt.
reset role;
select 'a1000000-0000-4000-8000-000000000003' as qr_member \gset
insert into public.memberships(member_id,gym_id,plan_id,status,visits_remaining)
values (:'qr_member',:'gym','c1000000-0000-4000-8000-000000000002','active',2);
set local role service_role;
select public.perform_check_in(:'qr_member',:'gym',:'tag',:'digest','qr') as scan \gset
select is(:'scan'::jsonb->>'status','checked_in','QR starts a visit');
select public.perform_check_in(:'qr_member',:'gym',:'tag',:'digest','nfc') as tap \gset
select is(:'tap'::jsonb->>'status','duplicate','NFC after QR is a duplicate');
select is(:'tap'::jsonb->>'id',:'scan'::jsonb->>'id','NFC returns the QR receipt');
select is((select visits_remaining from public.memberships where member_id=:'qr_member'),1,'QR then NFC costs one visit');
select is((select count(*) from public.check_ins where member_id=:'qr_member'),1::bigint,'QR then NFC creates one entry');
set local role authenticated;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select is((select source from public.recent_attendance() where id=(:'scan'::jsonb->>'id')::uuid),'qr','staff sees original QR method');
select ok(exists(select from pg_publication_tables where pubname='supabase_realtime'
  and schemaname='public' and tablename='check_ins'),'attendance is published for live updates');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
reset role;
-- Simulate the previous Manila day, safely outside the duplicate window.
update public.check_ins set checked_in_at=date_trunc('day',now(),'Asia/Manila')-interval '2 minutes'
  where member_id=:'qr_member';
set local role service_role;
select is(public.perform_check_in(:'qr_member',:'gym',:'tag',:'digest','nfc')->>'status','checked_in','a new Manila day starts another visit');
select is((select visits_remaining from public.memberships where member_id=:'qr_member'),0,'next day costs the last visit');
select is(public.perform_check_in(:'qr_member',:'gym',:'tag',:'digest','qr')->>'status','duplicate','retry on last visit still returns the receipt');
set local role authenticated;
select public.deactivate_nfc_tag(:'tag');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000004';
select is((select count(*) from public.recent_attendance()),0::bigint,'members cannot see staff feed');
set local role service_role;
select is(public.perform_check_in(:'person',:'gym',:'tag',:'digest','nfc')->>'status','invalid_tag','retired tag rejected before debounce');
select * from finish();
rollback;
