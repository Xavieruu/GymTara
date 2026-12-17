create table public.membership_plans (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null references public.gyms(id),
  name text not null check (btrim(name) <> ''),
  type text not null check (type in ('monthly', 'per_visit')),
  price_centavos integer not null check (price_centavos >= 0),
  visits_included integer,
  is_active boolean not null default true,
  unique (gym_id, id),
  check (case type when 'monthly' then visits_included is null
         else visits_included is not null and visits_included > 0 end)
);

create table public.memberships (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.profiles(id),
  gym_id uuid not null references public.gyms(id),
  plan_id uuid,
  status text not null default 'pending' check (status in ('pending', 'active', 'revoked')),
  valid_until timestamptz,
  visits_remaining integer check (visits_remaining >= 0),
  unique (member_id, gym_id),
  foreign key (gym_id, plan_id) references public.membership_plans(gym_id, id),
  check (num_nonnulls(valid_until, visits_remaining) <= 1),
  check (plan_id is not null or (valid_until is null and visits_remaining is null)),
  check (status <> 'active' or num_nonnulls(valid_until, visits_remaining) = 1),
  check ((valid_until at time zone 'Asia/Manila')::time = time '23:59:59')
);
create index memberships_gym_status_idx on public.memberships (gym_id, status);
create index memberships_plan_idx on public.memberships (plan_id, gym_id);

-- Owners can change price and availability, but plan type is fixed after creation.
create function private.check_membership_balance() returns trigger
language plpgsql set search_path = '' as $$
declare
  plan_type text;
begin
  select type into plan_type from public.membership_plans
    where id = new.plan_id and gym_id = new.gym_id;
  if (plan_type = 'monthly' and new.visits_remaining is not null)
     or (plan_type = 'per_visit' and new.valid_until is not null) then
    raise check_violation using message = 'Balance does not match plan type';
  end if;
  return new;
end;
$$;
create trigger check_membership_balance before insert or update on public.memberships
  for each row execute function private.check_membership_balance();

create table public.payments (
  id uuid primary key default gen_random_uuid(),
  membership_id uuid not null references public.memberships(id),
  provider text not null check (provider in ('paymongo', 'cash')),
  provider_ref text check (btrim(provider_ref) <> ''),
  amount_centavos integer not null check (amount_centavos >= 0),
  status text not null default 'pending' check (status in ('pending', 'paid', 'failed', 'cancelled')),
  paid_at timestamptz,
  recorded_by uuid references auth.users(id),
  unique (provider, provider_ref),
  check ((status = 'paid') = (paid_at is not null)),
  check (case provider when 'cash' then recorded_by is not null
         else provider_ref is not null and recorded_by is null end)
);
create index payments_membership_idx on public.payments (membership_id);
create index payments_recorder_idx on public.payments (recorded_by) where recorded_by is not null;

alter table public.membership_plans enable row level security;
alter table public.memberships enable row level security;
alter table public.payments enable row level security;
revoke all on public.membership_plans, public.memberships, public.payments
  from public, anon, authenticated;
grant select, insert, update, delete on public.membership_plans, public.memberships, public.payments
  to service_role;
grant select on public.memberships, public.membership_plans to authenticated;
grant select (id, membership_id, provider, amount_centavos, status, paid_at)
  on public.payments to authenticated;
grant insert (gym_id, name, type, price_centavos, visits_included, is_active),
  update (name, price_centavos, visits_included, is_active), delete
  on public.membership_plans to authenticated;

create policy memberships_read on public.memberships for select to authenticated
  using (member_id = (select auth.uid()) or gym_id in
    (select gym_id from public.gym_staff where user_id = (select auth.uid())));
-- Rely on membership RLS for the same scope on payment summaries.
create policy payments_read on public.payments for select to authenticated
  using (membership_id in (select id from public.memberships));
create policy member_read_gym on public.gyms for select to authenticated
  using (id in (select gym_id from public.memberships
    where member_id = (select auth.uid()) and status <> 'revoked'));
create policy member_read_plans on public.membership_plans for select to authenticated
  using (is_active and gym_id in (select gym_id from public.memberships
    where member_id = (select auth.uid()) and status <> 'revoked'));
create policy staff_read_plans on public.membership_plans for select to authenticated
  using (gym_id in (select gym_id from public.gym_staff where user_id = (select auth.uid())));
create policy owner_manage_plans on public.membership_plans for all to authenticated
  using (gym_id in (select gym_id from public.gym_staff
    where user_id = (select auth.uid()) and role = 'owner'));
