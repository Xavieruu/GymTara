create function private.enrollment_member() returns uuid
language plpgsql stable set search_path = '' as $$
declare
  caller uuid := auth.uid();
begin
  if not exists (
    select from auth.users u join public.profiles p on p.id=u.id
    where u.id=caller and u.email_confirmed_at is not null
      and p.age_confirmed_at is not null and p.consent_at is not null and p.consent_version='v1'
  ) then
    raise insufficient_privilege using message='Complete verification and onboarding first';
  end if;
  return caller;
end;
$$;
revoke all on function private.enrollment_member() from public, anon, authenticated;

create function public.start_membership() returns void
language plpgsql security definer set search_path = '' as $$
declare
  caller uuid := private.enrollment_member();
  gym uuid;
begin
  select id into strict gym from public.gyms;
  insert into public.memberships(member_id,gym_id) values(caller,gym)
    on conflict(member_id,gym_id) do nothing;
  if not exists (select from public.memberships where member_id=caller and gym_id=gym and status='pending') then
    raise insufficient_privilege using message='Cannot restart this membership';
  end if;
end;
$$;

create function public.select_membership_plan(requested_plan uuid, expected_price integer, expected_visits integer)
returns void language plpgsql security definer set search_path = '' as $$
declare
  caller uuid := private.enrollment_member();
  membership public.memberships%rowtype;
begin
  select * into membership from public.memberships
    where member_id=caller and status='pending' for update;
  if not found or exists (select from public.payments where membership_id=membership.id and status='pending') then
    raise insufficient_privilege using message='Plan selection is unavailable';
  end if;
  -- Compare what the member saw, never use client values to set a balance.
  perform from public.membership_plans where id=requested_plan and gym_id=membership.gym_id
    and is_active and price_centavos=expected_price
    and visits_included is not distinct from expected_visits for share;
  if not found then
    raise invalid_parameter_value using message='Refresh available plans';
  end if;
  update public.memberships set plan_id=requested_plan where id=membership.id;
end;
$$;

-- One consistent snapshot. Even staff using the member app see only their own data.
create function public.member_home() returns jsonb
language sql stable security invoker set search_path = '' as $$
  select jsonb_build_object(
    'gym', g.name, 'status', m.status, 'plan_id', m.plan_id,
    'plan', case when p.is_active then p.name end,
    'visits', m.visits_remaining,
    'expiry', (m.valid_until at time zone 'Asia/Manila')::date,
    'days', (m.valid_until at time zone 'Asia/Manila')::date - (now() at time zone 'Asia/Manila')::date,
    'locked', exists(select from public.payments where membership_id=m.id and status='pending'),
    'attendance', (select jsonb_agg(recent order by recent.checked_in_at desc) from (
      select checked_in_at, source from public.check_ins
      where member_id=m.member_id and gym_id=m.gym_id order by checked_in_at desc limit 3
    ) recent)
  ) from public.memberships m
  left join public.gyms g on g.id=m.gym_id
  left join public.membership_plans p on p.id=m.plan_id and p.gym_id=m.gym_id
  where m.member_id=(select auth.uid());
$$;
revoke all on function public.start_membership(), public.select_membership_plan(uuid,integer,integer),
  public.member_home() from public, anon;
grant execute on function public.start_membership(), public.select_membership_plan(uuid,integer,integer),
  public.member_home() to authenticated;
