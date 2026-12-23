begin;
create extension if not exists pgtap with schema extensions;
select no_plan();
select ok(exists(select from pg_policies where schemaname='private' and tablename='entrance_codes' and permissive='RESTRICTIVE' and roles @> array['anon','authenticated']::name[] and qual='false' and with_check='false'),'entrance digests deny direct access even with future permissive policies');
set local role authenticated;
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000001';
select public.register_nfc_tag('Front desk') as original \gset
select split_part(:'original',':',3) as club,split_part(:'original',':',4) as tag,
  'a1000000-0000-4000-8000-000000000004' as person \gset
select public.rotating_qr(:'tag') as code \gset
select isnt(:'code'::text,:'original','temporary secret differs from sticker');
select isnt(public.rotating_qr(:'tag'),:'code','new display gets fresh code');
select encode(sha256(convert_to(split_part(:'code',':',5),'UTF8')),'hex') as digest \gset
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select throws_ok(format('select public.rotating_qr(%L)',:'tag'),'42501',null,'only owner can issue');
select throws_ok('select * from private.entrance_codes','42501',null,'no client access to stored codes');
reset role;
insert into public.memberships(member_id,gym_id,plan_id,status,visits_remaining)
values (:'person',:'club','c1000000-0000-4000-8000-000000000002','active',2);
set local role service_role;
select is(public.perform_check_in(:'person',:'club',:'tag',:'digest','nfc')->>'status','invalid_tag','QR-only token');
select is(public.perform_check_in(:'person',:'club',:'tag',:'digest','qr')->>'status','checked_in','live code starts visit');
select is(public.perform_check_in(:'person',:'club',:'tag',:'digest','qr')->>'status','duplicate','no double charge');
reset role;
update private.entrance_codes set expires_at=now()-interval '1 second';
select is(public.perform_check_in(:'person',:'club',:'tag',:'digest','qr')->>'status','invalid_tag','reject expired before debounce');
select is((select visits_remaining from public.memberships where member_id=:'person'),1,'one visit deducted');
select * from finish();
rollback;
