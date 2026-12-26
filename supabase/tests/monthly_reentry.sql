begin;
create extension if not exists pgtap with schema extensions;
select no_plan();
set local role authenticated;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
select public.register_nfc_tag('Monthly re-entry test') as sticker \gset
select split_part(:'sticker',':',3) as club, split_part(:'sticker',':',4) as tag,
  'a1000000-0000-4000-8000-000000000004' as person \gset
select public.rotating_qr(:'tag') as first_code, public.rotating_qr(:'tag') as next_code \gset
select encode(sha256(convert_to(split_part(:'first_code',':',5),'UTF8')),'hex') as first_qr,
  encode(sha256(convert_to(split_part(:'next_code',':',5),'UTF8')),'hex') as next_qr,
  encode(sha256(convert_to(split_part(:'sticker',':',5),'UTF8')),'hex') as nfc \gset
reset role;
insert into public.memberships(member_id,gym_id,plan_id,status,valid_until)
values (:'person',:'club','c1000000-0000-4000-8000-000000000001','active', date_trunc('day',now(),'Asia/Manila') + interval '31 days' - interval '1 second');
set local role service_role;
select is(public.perform_check_in(:'person',:'club',:'tag',:'first_qr','qr')->>'status','checked_in','first monthly QR visit');
select is(public.perform_check_in(:'person',:'club',:'tag',:'nfc','nfc')->>'status','duplicate','NFC shares the window');
select is(public.perform_check_in(:'person',:'club',:'tag',:'next_qr','qr')->>'status','duplicate','rotation does not reset the window');
select is((select count(*) from public.check_ins where member_id=:'person'),1::bigint,'one attendance row');
reset role;
update public.check_ins set checked_in_at=clock_timestamp()-interval '2 minutes' where member_id=:'person';
set local role service_role;
select is(public.perform_check_in(:'person',:'club',:'tag',:'next_qr','qr')->>'status','checked_in','a new entry after two minutes');
select is((select count(*) from public.check_ins where member_id=:'person'),2::bigint,'two separate entries');
select is((select count(*) from public.check_ins where member_id=:'person' and counts_as_visit),0::bigint,'monthly entries never debit visits');
select * from finish();
rollback;
