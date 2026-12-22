-- Keep existing history intact. An existing staff assignment takes precedence.
create function private.require_customer() returns trigger
language plpgsql security definer set search_path='' as $$
declare person uuid;
begin
  if tg_table_name = 'profiles' then
    person := new.id;
  elsif tg_table_name = 'payments' then
    select member_id into person from public.memberships where id = new.membership_id;
  else
    person := new.member_id;
  end if;
  -- Serialize new enrollments with staff assignments for the same identity.
  if tg_table_name = 'memberships' and tg_op = 'INSERT' then
    perform from public.profiles where id = person for update;
  end if;
  if exists (select from public.gym_staff where user_id = person) then
    raise insufficient_privilege using message='Use a separate customer account';
  end if;
  return new;
end;
$$;
revoke all on function private.require_customer() from public, anon, authenticated;

create trigger customer_profile before update of username, age_confirmed_at, consent_at, consent_version
  on public.profiles for each row execute function private.require_customer();
create trigger customer_membership before insert or update on public.memberships
  for each row execute function private.require_customer();
create trigger customer_payment before insert on public.payments
  for each row execute function private.require_customer();
create trigger customer_visit before insert on public.check_ins
  for each row execute function private.require_customer();

create function private.require_separate_staff_account() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  perform from public.profiles where id = new.user_id for update;
  if exists (select from public.memberships where member_id = new.user_id) then
    raise insufficient_privilege using message='Use a separate staff account';
  end if;
  return new;
end;
$$;
revoke all on function private.require_separate_staff_account() from public, anon, authenticated;
create trigger separate_staff_account before insert or update of user_id on public.gym_staff
  for each row execute function private.require_separate_staff_account();

-- member_home and member_dashboard use invoker privileges.
create policy exclude_staff_self_membership on public.memberships as restrictive
  for select to authenticated using (
    member_id <> (select auth.uid()) or
    not exists (select from public.gym_staff where user_id = (select auth.uid()))
  );

create or replace function public.staff_members()
returns table (membership_id uuid, full_name text, username text, status text, last_visit timestamptz)
language plpgsql stable security definer set search_path='' as $$
begin
  if not exists (select from public.gym_staff where user_id=auth.uid()) then
    raise insufficient_privilege;
  end if;
  return query
    select m.id, nullif(btrim(p.full_name),''), p.username,
      case when m.status='active' and (m.valid_until<now() or m.visits_remaining=0)
        then 'expired' else m.status end,
      (select max(c.checked_in_at) from public.check_ins c
       where c.member_id=m.member_id and c.gym_id=m.gym_id)
    from public.memberships m join public.profiles p on p.id=m.member_id
    join public.gym_staff s on s.gym_id=m.gym_id and s.user_id=auth.uid()
    where not exists (select from public.gym_staff assigned where assigned.user_id=m.member_id)
    order by (m.status='pending') desc, coalesce(p.full_name,p.username), m.id;
end;
$$;
