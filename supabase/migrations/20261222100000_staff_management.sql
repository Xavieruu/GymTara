-- Invitations are bound to a verified address, never to a shareable token.
create table private.staff_invitations (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null references public.gyms,
  email text not null,
  invited_by uuid not null,
  expires_at timestamptz not null default (now() + interval '7 days'),
  unique(gym_id,email)
);
create table private.staff_events (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null references public.gyms,
  actor_id uuid not null,
  action text not null check(action in ('invite','accept','cancel','revoke')),
  target_id uuid not null,
  created_at timestamptz not null default now()
);
alter table private.staff_invitations enable row level security;
alter table private.staff_events enable row level security;
-- Deny all client access. Only the guarded routines below use these tables.
revoke all on private.staff_invitations, private.staff_events from public, anon, authenticated;

create function private.owner_gym() returns uuid
language plpgsql set search_path='' as $$
declare club uuid;
begin
  select gym_id into club from public.gym_staff
    where user_id=auth.uid() and role='owner' for share;
  if not found then raise insufficient_privilege; end if;
  return club;
end;
$$;
revoke all on function private.owner_gym() from public, anon, authenticated;

create function public.staff_roster()
returns table(entry_id uuid, email text, kind text, added_at timestamptz, expires_at timestamptz)
language plpgsql security definer set search_path='' as $$
declare club uuid := private.owner_gym();
begin
  return query
    select s.user_id,u.email::text,s.role,s.created_at,null::timestamptz
      from public.gym_staff s join auth.users u on u.id=s.user_id where s.gym_id=club
    union all
    select i.id,i.email,'pending',null::timestamptz,i.expires_at
      from private.staff_invitations i where i.gym_id=club and i.expires_at>now()
    order by 3,2;
end;
$$;

create function public.invite_staff(address text) returns void
language plpgsql security definer set search_path='' as $$
declare
  club uuid := private.owner_gym();
  mail text := lower(btrim(address));
  invitation uuid;
begin
  if mail is null or length(mail)>254 or mail !~ '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$' then
    raise invalid_parameter_value;
  end if;
  if exists (select from auth.users u where lower(u.email)=mail and
    (exists(select from public.gym_staff where user_id=u.id) or
     exists(select from public.memberships where member_id=u.id) or
     exists(select from public.profiles where id=u.id and consent_at is not null))) then
    raise exception using errcode='P0001',message='Address unavailable';
  end if;
  insert into private.staff_invitations(gym_id,email,invited_by)
    values(club,mail,auth.uid())
    on conflict(gym_id,email) do update set id=excluded.id,invited_by=excluded.invited_by,expires_at=excluded.expires_at
    where staff_invitations.expires_at<=now()
    returning id into invitation;
  if not found then raise unique_violation; end if;
  insert into private.staff_events values(default,club,auth.uid(),'invite',invitation,default);
end;
$$;

-- Only the intended recipient can see a pending invitation.
create function public.my_staff_invitation() returns uuid
language sql stable security definer set search_path='' as $$
  select i.id from private.staff_invitations i
  join auth.users u on lower(u.email)=i.email
  join public.gym_staff s on s.user_id=i.invited_by and s.gym_id=i.gym_id and s.role='owner'
  where u.id=auth.uid() and u.email_confirmed_at is not null and u.deleted_at is null
    and i.expires_at>now()
$$;

create function public.accept_staff_invitation(invitation uuid) returns void
language plpgsql security definer set search_path='' as $$
declare
  person uuid := auth.uid();
  club uuid;
begin
  perform from auth.users where id=person for share;
  perform from public.profiles where id=person and consent_at is null for update;
  if not found then raise insufficient_privilege; end if;
  delete from private.staff_invitations where id=invitation and id=public.my_staff_invitation()
    returning gym_id into club;
  if not found then raise insufficient_privilege; end if;
  -- The assignment trigger also denies accounts enrolled after invitation.
  insert into public.gym_staff(gym_id,user_id,role) values(club,person,'staff');
  insert into private.staff_events values(default,club,person,'accept',invitation,default);
end;
$$;

-- Check the exact grant so an old browser tab cannot revoke a newer assignment.
create function public.remove_staff_access(entry uuid, granted_at timestamptz default null) returns void
language plpgsql security definer set search_path='' as $$
declare club uuid := private.owner_gym();
begin
  if granted_at is null then
    delete from private.staff_invitations where id=entry and gym_id=club;
  else
    delete from public.gym_staff where user_id=entry and gym_id=club and role='staff' and created_at=granted_at;
  end if;
  if not found then raise insufficient_privilege; end if;
  insert into private.staff_events values(default,club,auth.uid(),
    case when granted_at is null then 'cancel' else 'revoke' end,entry,default);
end;
$$;

revoke all on function public.staff_roster(),public.invite_staff(text),public.my_staff_invitation(),
  public.accept_staff_invitation(uuid),public.remove_staff_access(uuid,timestamptz) from public,anon;
grant execute on function public.staff_roster(),public.invite_staff(text),public.my_staff_invitation(),
  public.accept_staff_invitation(uuid),public.remove_staff_access(uuid,timestamptz) to authenticated;
