create table public.gyms (
  id uuid primary key default gen_random_uuid(),
  name text not null check (btrim(name) <> ''),
  address text,
  join_code text not null unique check (btrim(join_code) <> ''),
  created_at timestamptz not null default now()
);

create table public.gym_staff (
  gym_id uuid references public.gyms(id),
  user_id uuid references auth.users(id) on delete cascade,
  role text not null check (role in ('owner', 'staff')),
  created_at timestamptz not null default now(),
  primary key (gym_id, user_id)
);
create index gym_staff_user_id_idx on public.gym_staff (user_id);

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  phone text,
  phone_verified boolean not null default false,
  age_confirmed_at timestamptz,
  consent_version text,
  consent_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.gyms enable row level security;
alter table public.gym_staff enable row level security;
alter table public.profiles enable row level security;
revoke all on public.gyms, public.gym_staff, public.profiles from public, anon, authenticated;
grant select on public.gyms, public.gym_staff, public.profiles to authenticated;
grant update (name, address, join_code) on public.gyms to authenticated;
grant update (full_name, phone) on public.profiles to authenticated;
grant select, insert, update, delete on public.gyms, public.gym_staff, public.profiles to service_role;

create policy staff_read_self on public.gym_staff for select to authenticated
  using (user_id = (select auth.uid()));
-- Add member access once memberships exist.
create policy staff_read_gym on public.gyms for select to authenticated
  using (id in (select gym_id from public.gym_staff where user_id = (select auth.uid())));
create policy owner_update_gym on public.gyms for update to authenticated
  using (id in (select gym_id from public.gym_staff
    where user_id = (select auth.uid()) and role = 'owner'));
create policy profiles_read_self on public.profiles for select to authenticated
  using (id = (select auth.uid()));
create policy profiles_update_self on public.profiles for update to authenticated
  using (id = (select auth.uid()));

create schema if not exists private;
create function private.protect_verified_phone() returns trigger
language plpgsql set search_path = '' as $$
begin
  if old.phone_verified and new.phone is distinct from old.phone
     and current_user = 'authenticated' then
    raise insufficient_privilege using message = 'Verified phone requires re-verification';
  end if;
  return new;
end;
$$;
create trigger protect_verified_phone before update of phone on public.profiles
  for each row execute function private.protect_verified_phone();

-- Never trust signup metadata for roles, consent, or verification.
create function private.create_profile() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id) values (new.id);
  return new;
end;
$$;
revoke execute on function private.create_profile() from public, anon, authenticated;
create trigger create_profile after insert on auth.users
  for each row execute function private.create_profile();
insert into public.profiles (id) select id from auth.users;
