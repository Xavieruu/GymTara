-- Legacy accounts can keep using the app until they choose a username.
alter table public.profiles add column username text
  check (username ~ '^[A-Za-z0-9_]{3,24}$');
create unique index profiles_username_idx on public.profiles (lower(username))
  where username is not null;

create function public.save_member_profile(requested_username text,
  confirmed_18 boolean default null, accepted boolean default null, notice_version text default null)
returns void language plpgsql security definer set search_path='' as $$
declare
  handle text := btrim(requested_username);
  caller uuid;
begin
  if handle is null or handle !~ '^[A-Za-z0-9_]{3,24}$' then
    raise invalid_parameter_value using message='Invalid username';
  end if;
  -- A conflict rolls back the whole onboarding transaction, including consent.
  if num_nonnulls(confirmed_18,accepted,notice_version)>0 then
    perform public.accept_onboarding(confirmed_18,accepted,notice_version);
  end if;
  caller := private.enrollment_member();
  update public.profiles set username=handle where id=caller;
end;
$$;
revoke all on function public.save_member_profile(text,boolean,boolean,text) from public,anon;
grant execute on function public.save_member_profile(text,boolean,boolean,text) to authenticated;

-- Recreate because the table return type now includes the public handle.
drop function public.staff_members();
create function public.staff_members()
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
    order by (m.status='pending') desc, coalesce(p.full_name,p.username), m.id;
end;
$$;
revoke all on function public.staff_members() from public,anon;
grant execute on function public.staff_members() to authenticated;
