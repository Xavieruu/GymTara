-- Uses the local demo gyms. Test-only attendance rolls back.
begin;
create extension if not exists pgtap with schema extensions;
select plan(34);

select is((select count(*) from pg_class where relnamespace = 'public'::regnamespace
  and relname in ('nfc_tags','check_ins','audit_log') and relrowsecurity),
  3::bigint, 'RLS enabled on all attendance tables');
select ok(not has_any_column_privilege('anon', t, 'select,insert,update')
  and not has_table_privilege('anon', t, 'delete'), 'no anonymous access to ' || t)
from unnest(array['public.nfc_tags','public.check_ins','public.audit_log']) t;
select ok(not has_any_column_privilege('authenticated', t, 'insert,update')
  and not has_table_privilege('authenticated', t, 'delete,truncate'), 'no client writes to ' || t)
from unnest(array['public.nfc_tags','public.check_ins','public.audit_log']) t;
select ok(not has_table_privilege('service_role', t, 'update,delete,truncate'),
  'server can only append to ' || t)
from unnest(array['public.check_ins','public.audit_log']) t;
select ok(exists(select 1 from pg_publication_tables where pubname='supabase_realtime'
  and schemaname='public' and tablename='check_ins'), 'attendance published for Realtime');

select throws_ok($$insert into public.nfc_tags (gym_id,label,token_hash)
  values ('ae608191-14f5-48c6-ba3e-0caf44a80a0f','Test','raw text')$$,
  '23514',null,'reject malformed digest');
select throws_ok($$insert into public.audit_log (gym_id,actor_id,action,target_member_id)
  values ('ae608191-14f5-48c6-ba3e-0caf44a80a0f','a1000000-0000-4000-8000-000000000003',
  'view_member_detail','a2000000-0000-4000-8000-000000000001')$$,
  '23514',null,'audit actor must work at the gym');
select throws_ok($$insert into public.audit_log (gym_id,actor_id,action,target_member_id)
  values ('ae608191-14f5-48c6-ba3e-0caf44a80a0f','a1000000-0000-4000-8000-000000000002',
  'view_member_detail','a2000000-0000-4000-8000-000000000002')$$,
  '23503',null,'audit target must belong to the gym');

select is((select count(*) from public.check_ins c join public.audit_log a using(id)
  join public.memberships m on (m.member_id,m.gym_id) = (c.member_id,c.gym_id)
  join public.payments p on p.membership_id=m.id and p.id::text like 'e1000000-0000-4000-8000-00000000000_'
  where c.id::text like 'f2000000-0000-4000-8000-00000000000_' and c.checked_in_at >= p.paid_at
    and a.action='manual_check_in' and a.target_member_id=c.member_id),3::bigint,
  'manual demo attendance follows payment and has matching audits');
select is((select action from public.audit_log where id='e1000000-0000-4000-8000-000000000001'),
  'cash_payment','demo cash payment has an audit entry');

-- Two sides of midnight in Manila, within a single UTC date.
set local role service_role;
insert into public.nfc_tags (id,gym_id,label,token_hash) values
  ('f0000000-0000-4000-8000-000000000099','b2000000-0000-4000-8000-000000000002',
   'Temporary',encode(sha256(gen_random_uuid()::text::bytea),'hex'));
insert into public.audit_log (gym_id,actor_id,action,target_member_id) values
  ('b2000000-0000-4000-8000-000000000002','a1000000-0000-4000-8000-000000000003',
   'view_member_detail','a2000000-0000-4000-8000-000000000002');
insert into public.check_ins (member_id,gym_id,tag_id,checked_in_at,source,counts_as_visit)
select 'a2000000-0000-4000-8000-000000000002','b2000000-0000-4000-8000-000000000002',
  'f0000000-0000-4000-8000-000000000099', at_time, method, billable
from (values
  ('2031-01-01 15:58+00'::timestamptz,'nfc',true),
  ('2031-01-01 16:01+00'::timestamptz,'qr',true),
  ('2031-01-01 16:05+00'::timestamptz,'nfc',false)
) as taps(at_time,method,billable);
reset role;
select is((select count(*) from public.check_ins where tag_id='f0000000-0000-4000-8000-000000000099'
  and counts_as_visit),2::bigint,'one billable tap on each Manila day');
select throws_ok($$insert into public.check_ins (member_id,gym_id,checked_in_at,source,counts_as_visit)
  values ('a2000000-0000-4000-8000-000000000002','b2000000-0000-4000-8000-000000000002',
  '2031-01-02 01:00+00','manual',true)$$,'23505',null,'second billable tap blocked across UTC midnight');
select throws_ok($$insert into public.check_ins (member_id,gym_id,tag_id,source,counts_as_visit)
  values ('a2000000-0000-4000-8000-000000000001','ae608191-14f5-48c6-ba3e-0caf44a80a0f',
  'f0000000-0000-4000-8000-000000000099','nfc',false)$$,'23503',null,'cross-gym tag blocked');
select throws_ok($$insert into public.check_ins (member_id,gym_id,source,counts_as_visit)
  values ('a2000000-0000-4000-8000-000000000001','b2000000-0000-4000-8000-000000000002',
  'manual',false)$$,'23503',null,'cross-gym membership blocked');
select throws_ok($$insert into public.check_ins (member_id,gym_id,source,counts_as_visit)
  values ('a2000000-0000-4000-8000-000000000002','b2000000-0000-4000-8000-000000000002',
  'qr',false)$$,'23514',null,'QR requires a tag');
select throws_ok($$insert into public.check_ins (member_id,gym_id,tag_id,source,counts_as_visit)
  values ('a2000000-0000-4000-8000-000000000002','b2000000-0000-4000-8000-000000000002',
  'f0000000-0000-4000-8000-000000000099','manual',false)$$,'23514',null,'manual entry cannot use a tag');

set local role authenticated;
set local request.jwt.claim.sub='a2000000-0000-4000-8000-000000000001';
select is((select array_agg(distinct member_id) from public.check_ins),
  array['a2000000-0000-4000-8000-000000000001'::uuid],'member reads only own taps');
select is((select count(id) from public.nfc_tags),0::bigint,'member cannot list tags');
select is((select count(*) from public.audit_log),0::bigint,'member cannot read audits');
select throws_ok($$insert into public.check_ins default values$$,'42501',null,'member cannot forge a tap');
set local request.jwt.claim.sub='a2000000-0000-4000-8000-000000000003';
select is((select count(*) from public.check_ins),0::bigint,'no other member history in same gym');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000002';
select is((select array_agg(distinct gym_id) from public.check_ins),
  array['ae608191-14f5-48c6-ba3e-0caf44a80a0f'::uuid],'staff sees only own gym attendance');
select is((select array_agg(distinct gym_id) from public.nfc_tags),
  array['ae608191-14f5-48c6-ba3e-0caf44a80a0f'::uuid],'staff sees only own gym tags');
select is((select count(*) from public.audit_log),0::bigint,'staff cannot access audit history');
select throws_ok($$select token_hash from public.nfc_tags$$,'42501',null,'hash hidden from staff');
set local request.jwt.claim.sub='a1000000-0000-4000-8000-000000000003';
select is((select array_agg(distinct gym_id) from public.audit_log),
  array['b2000000-0000-4000-8000-000000000002'::uuid],'owner sees only own gym audits');
select throws_ok($$select token_hash from public.nfc_tags$$,'42501',null,'hash hidden from owner');
select throws_ok($$update public.nfc_tags set is_active=true$$,'42501',null,'owner cannot bypass tag function');
select throws_ok($$delete from public.audit_log$$,'42501',null,'owner cannot erase audits');
reset role;
select * from finish();
rollback;
