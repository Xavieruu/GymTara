-- Disposable local experiment only. Kept outside production migrations.
begin;
create schema if not exists nfc_spike;
revoke all on schema nfc_spike from public, anon, authenticated;
create table if not exists nfc_spike.check_ins (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null,
  tag_id uuid not null,
  checked_in_at timestamptz not null default now()
);
alter table nfc_spike.check_ins enable row level security;
revoke all on nfc_spike.check_ins from public, anon, authenticated;
-- Default deny for clients. Only the local service role needs insert and receipt access.
grant usage on schema nfc_spike to service_role;
grant insert (gym_id, tag_id), select (id) on nfc_spike.check_ins to service_role;
create or replace function public.record_spike(gym_id uuid, tag_id uuid)
returns uuid language sql security invoker set search_path = '' as $$
  insert into nfc_spike.check_ins (gym_id, tag_id) values ($1, $2) returning id;
$$;
revoke all on function public.record_spike(uuid, uuid) from public, anon, authenticated;
grant execute on function public.record_spike(uuid, uuid) to service_role;
notify pgrst, 'reload schema';
commit;
