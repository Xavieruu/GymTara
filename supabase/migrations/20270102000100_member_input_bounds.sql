-- Apply to new writes immediately. Validate historical rows separately after
-- reviewing exceptions, without changing a member's identity in a migration.
alter table public.profiles add constraint profile_name_bounds
  check (char_length(full_name) <= 80 and full_name !~ '[[:cntrl:]]') not valid,
  add constraint profile_phone_bounds
  check (char_length(phone) <= 32 and phone !~ '[[:cntrl:]]') not valid;
alter table public.membership_plans add constraint plan_name_bounds
  check (char_length(name) <= 80 and name !~ '[[:cntrl:]]') not valid;

-- Calendar reads filter by member and time without specifying gym_id.
create index check_ins_calendar_idx on public.check_ins
  (member_id, checked_in_at desc, id) include (source);

-- reserve_checkout already holds the membership row lock. Limit new provider
-- sessions across workers without counting reads of an existing checkout URL.
create function private.limit_checkout_starts() returns trigger
language plpgsql set search_path='' as $$
begin
  if exists (
    select from public.payments where membership_id=new.membership_id
      and checkout_started_at > clock_timestamp()-interval '1 minute'
    offset 4
  ) then
    raise sqlstate 'PT429' using message='Wait one minute before starting another checkout';
  end if;
  return new;
end;
$$;
revoke all on function private.limit_checkout_starts() from public,anon,authenticated,service_role;
create trigger limit_checkout_starts before insert on public.payments
  for each row when (new.checkout_started_at is not null)
  execute function private.limit_checkout_starts();
