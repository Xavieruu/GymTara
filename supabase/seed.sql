-- Local fixtures only. No real contacts, passwords, or consent records.
insert into public.gyms (id, name, address, join_code) values
  ('ae608191-14f5-48c6-ba3e-0caf44a80a0f', 'Silog Strength Club', 'Demo Arcade, Quezon City', 'SILOG01'),
  ('b2000000-0000-4000-8000-000000000002', 'Alon Fitness', 'Sample Plaza, Pasig City', 'ALON02')
on conflict (id) do nothing;

-- The auth trigger creates the profile. Only assign roles for freshly inserted
-- accounts, so rerunning the seed cannot promote an existing user.
do $$
declare
  person record;
  uid uuid;
  mail text;
begin
  for person in select * from (values
    ('a1000000-0000-4000-8000-000000000001', 'mika', 'Mika Reyes', 'SILOG01', 'owner'),
    ('a1000000-0000-4000-8000-000000000002', 'nico', 'Nico Santos', 'SILOG01', 'staff'),
    ('a1000000-0000-4000-8000-000000000003', 'bea', 'Bea Cruz', 'ALON02', 'owner'),
    ('a1000000-0000-4000-8000-000000000004', 'jules', 'Jules Ramos', null, null),
    ('a2000000-0000-4000-8000-000000000001', 'lina', 'Lina Garcia', null, null),
    ('a2000000-0000-4000-8000-000000000002', 'enzo', 'Enzo Lim', null, null),
    ('a2000000-0000-4000-8000-000000000003', 'sam', 'Sam Flores', null, null)
  ) as accounts(id, handle, full_name, code, staff_role)
  loop
    uid := person.id::uuid;
    mail := person.handle || '@gymtara.example';
    insert into auth.users (instance_id, id, aud, role, email, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      confirmation_token, recovery_token, email_change, email_change_token_new)
    values ('00000000-0000-0000-0000-000000000000', uid, 'authenticated',
      'authenticated', mail, now(), '{"provider":"email","providers":["email"]}',
      '{}', now(), now(), '', '', '', '')
    on conflict (id) do nothing;
    if not found then continue; end if;

    insert into auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
    values (uid::text, uid, jsonb_build_object('sub', uid, 'email', mail, 'email_verified', true),
      'email', now(), now());
    update public.profiles set full_name = person.full_name where id = uid;
    if person.staff_role is not null then
      insert into public.gym_staff (gym_id, user_id, role)
      values ((select id from public.gyms where join_code = person.code), uid, person.staff_role);
    end if;
  end loop;
end $$;

-- Fictional prices in centavos. These rows never call a payment provider.
insert into public.membership_plans (id, gym_id, name, type, price_centavos, visits_included) values
  ('c1000000-0000-4000-8000-000000000001', 'ae608191-14f5-48c6-ba3e-0caf44a80a0f', 'Monthly Unlimited', 'monthly', 85000, null),
  ('c1000000-0000-4000-8000-000000000002', 'ae608191-14f5-48c6-ba3e-0caf44a80a0f', '5-Visit Pass', 'per_visit', 35000, 5),
  ('c1000000-0000-4000-8000-000000000003', 'b2000000-0000-4000-8000-000000000002', 'Monthly Unlimited', 'monthly', 120000, null),
  ('c1000000-0000-4000-8000-000000000004', 'b2000000-0000-4000-8000-000000000002', '10-Visit Pass', 'per_visit', 80000, 10)
on conflict (id) do nothing;

insert into public.memberships (id, member_id, gym_id, plan_id, status, valid_until, visits_remaining)
select demo.id::uuid, demo.member_id::uuid, plan.gym_id, plan.id, demo.status,
  case when demo.status = 'active' and plan.type = 'monthly' then
    (((now() at time zone 'Asia/Manila' + interval '1 month')::date + time '23:59:59')
      at time zone 'Asia/Manila') end, demo.visits
from (values
  ('d1000000-0000-4000-8000-000000000001', 'a2000000-0000-4000-8000-000000000001', 'c1000000-0000-4000-8000-000000000001', 'active', null),
  ('d1000000-0000-4000-8000-000000000002', 'a2000000-0000-4000-8000-000000000002', 'c1000000-0000-4000-8000-000000000004', 'active', 8),
  ('d1000000-0000-4000-8000-000000000003', 'a2000000-0000-4000-8000-000000000003', 'c1000000-0000-4000-8000-000000000002', 'pending', null)
) as demo(id, member_id, plan_id, status, visits)
join public.membership_plans plan on plan.id = demo.plan_id::uuid
on conflict (id) do nothing;

insert into public.payments (id, membership_id, provider, provider_ref, amount_centavos, status, paid_at, recorded_by) values
  ('e1000000-0000-4000-8000-000000000001', 'd1000000-0000-4000-8000-000000000001', 'cash', null, 85000, 'paid', now(), 'a1000000-0000-4000-8000-000000000002'),
  ('e1000000-0000-4000-8000-000000000002', 'd1000000-0000-4000-8000-000000000002', 'paymongo', 'demo_paid_001', 80000, 'paid', now() - interval '48 hours', null),
  ('e1000000-0000-4000-8000-000000000003', 'd1000000-0000-4000-8000-000000000003', 'paymongo', 'demo_pending_001', 35000, 'pending', null, null)
on conflict (id) do nothing;

-- Retired dummy tags. Discard the random input immediately. Never register
-- the Phase 0 sticker or copy a real token into this file.
insert into public.nfc_tags (id, gym_id, label, token_hash, is_active)
select tag.id::uuid, tag.gym_id::uuid, tag.label,
  encode(sha256(gen_random_uuid()::text::bytea), 'hex'), false
from (values
  ('f1000000-0000-4000-8000-000000000001','ae608191-14f5-48c6-ba3e-0caf44a80a0f','Silog demo entrance'),
  ('f1000000-0000-4000-8000-000000000002','b2000000-0000-4000-8000-000000000002','Alon demo entrance')
) as tag(id, gym_id, label)
on conflict (id) do nothing;

-- Start at payment time. Enzo's second billable visit falls on a later Manila day.
insert into public.check_ins (id, member_id, gym_id, source, checked_in_at, counts_as_visit)
select tap.id::uuid, m.member_id, m.gym_id, 'manual',
  least(p.paid_at + tap.delay, now()), tap.billable
from (values
  ('f2000000-0000-4000-8000-000000000001','e1000000-0000-4000-8000-000000000001',interval '0',false),
  ('f2000000-0000-4000-8000-000000000002','e1000000-0000-4000-8000-000000000002',interval '0',true),
  ('f2000000-0000-4000-8000-000000000003','e1000000-0000-4000-8000-000000000002',interval '24 hours',true)
) as tap(id, payment_id, delay, billable)
join public.payments p on p.id = tap.payment_id::uuid
join public.memberships m on m.id = p.membership_id
where p.status = 'paid' and (tap.delay = interval '0' or
  (p.paid_at at time zone 'Asia/Manila')::date < (now() at time zone 'Asia/Manila')::date)
on conflict (id) do nothing;

-- Reuse each fixture's ID for its matching audit event in the separate table.
with events as (
  select c.id, c.gym_id, actor.id::uuid as actor_id, 'manual_check_in' as action,
    c.member_id, c.checked_in_at as happened_at
  from (values
    ('f2000000-0000-4000-8000-000000000001','a1000000-0000-4000-8000-000000000002'),
    ('f2000000-0000-4000-8000-000000000002','a1000000-0000-4000-8000-000000000003'),
    ('f2000000-0000-4000-8000-000000000003','a1000000-0000-4000-8000-000000000003')
  ) as actor(tap_id,id)
  join public.check_ins c on c.id = actor.tap_id::uuid
  union all
  select p.id, m.gym_id, p.recorded_by, 'cash_payment', m.member_id, p.paid_at
  from public.payments p join public.memberships m on m.id = p.membership_id
  where p.id = 'e1000000-0000-4000-8000-000000000001' and p.status = 'paid'
)
insert into public.audit_log (id, gym_id, actor_id, action, target_member_id, created_at)
select id, gym_id, actor_id, action, member_id, happened_at from events e
where not exists (select 1 from public.audit_log a where a.id = e.id)
on conflict (id) do nothing;
