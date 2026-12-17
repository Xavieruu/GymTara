create table public.nfc_tags (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null references public.gyms(id),
  label text not null check (btrim(label) <> ''),
  token_hash text not null check (token_hash ~ '^[0-9a-f]{64}$'),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (gym_id, id)
);

create table public.check_ins (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.profiles(id),
  gym_id uuid not null references public.gyms(id),
  tag_id uuid,
  checked_in_at timestamptz not null default now(),
  source text not null check (source in ('nfc', 'qr', 'manual')),
  counts_as_visit boolean not null,
  check ((source = 'manual') = (tag_id is null)),
  foreign key (member_id, gym_id) references public.memberships(member_id, gym_id),
  foreign key (gym_id, tag_id) references public.nfc_tags(gym_id, id)
);
create index check_ins_gym_time_idx on public.check_ins (gym_id, checked_in_at desc);
create index check_ins_member_gym_time_idx on public.check_ins (member_id, gym_id, checked_in_at desc);
create index check_ins_tag_idx on public.check_ins (tag_id, gym_id) where tag_id is not null;
-- Guard against concurrent double billing while allowing non-billable return visits.
create unique index check_ins_one_billable_visit on public.check_ins
  (member_id, gym_id, ((checked_in_at at time zone 'Asia/Manila')::date))
  where counts_as_visit;

create table public.audit_log (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null references public.gyms(id),
  actor_id uuid not null references auth.users(id),
  action text not null check (btrim(action) <> ''),
  target_member_id uuid not null,
  created_at timestamptz not null default now(),
  foreign key (target_member_id, gym_id) references public.memberships(member_id, gym_id)
);
create index audit_log_gym_time_idx on public.audit_log (gym_id, created_at desc);
create index audit_log_actor_idx on public.audit_log (actor_id);
create index audit_log_target_idx on public.audit_log (target_member_id, gym_id);

-- Validate staff at insertion without tying historical events to a continuing job.
create function private.check_audit_actor() returns trigger
language plpgsql set search_path = '' as $$
begin
  if not exists (select 1 from public.gym_staff
    where gym_id = new.gym_id and user_id = new.actor_id) then
    raise check_violation using message = 'Audit actor must be staff of this gym';
  end if;
  return new;
end;
$$;
create trigger check_audit_actor before insert on public.audit_log
  for each row execute function private.check_audit_actor();

alter table public.nfc_tags enable row level security;
alter table public.check_ins enable row level security;
alter table public.audit_log enable row level security;
revoke all on public.nfc_tags, public.check_ins, public.audit_log
  from public, anon, authenticated, service_role;

grant select, insert, update (label, is_active) on public.nfc_tags to service_role;
grant select, insert on public.check_ins, public.audit_log to service_role;
grant select (id, gym_id, label, is_active, created_at) on public.nfc_tags to authenticated;
grant select on public.check_ins, public.audit_log to authenticated;

create policy staff_read_tags on public.nfc_tags for select to authenticated
  using (gym_id in (select gym_id from public.gym_staff where user_id = (select auth.uid())));
create policy read_attendance on public.check_ins for select to authenticated
  using (member_id = (select auth.uid()) or gym_id in
    (select gym_id from public.gym_staff where user_id = (select auth.uid())));
create policy owner_read_audit on public.audit_log for select to authenticated
  using (gym_id in (select gym_id from public.gym_staff
    where user_id = (select auth.uid()) and role = 'owner'));

alter publication supabase_realtime add table public.check_ins;
