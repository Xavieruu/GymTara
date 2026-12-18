-- Only consolidate the exact legacy local demo. Unexpected gym data must
-- abort the migration rather than being reassigned or removed implicitly.
do $$
declare
  club constant uuid := 'ae608191-14f5-48c6-ba3e-0caf44a80a0f';
  legacy constant uuid := 'b2000000-0000-4000-8000-000000000002';
  demo_member constant uuid := 'a2000000-0000-4000-8000-000000000002';
  pass constant uuid := 'c1000000-0000-4000-8000-000000000004';
begin
  if not exists (select 1 from public.gyms where id = legacy and name = 'Alon Fitness'
                 and join_code = 'ALON02') then
    return;
  end if;

  if not exists (select 1 from public.gyms where id = club)
    or exists (select 1 from public.check_ins where gym_id = legacy and id not in
      ('f2000000-0000-4000-8000-000000000002','f2000000-0000-4000-8000-000000000003'))
    or exists (select 1 from public.audit_log where gym_id = legacy and id not in
      ('f2000000-0000-4000-8000-000000000002','f2000000-0000-4000-8000-000000000003'))
  then raise exception 'Unexpected demo history. Review before consolidating.'; end if;

  -- Keep the pass, payment, attendance, and original audit actors together.
  -- One statement lets the composite foreign keys check the complete move.
  with moved_plan as (
    update public.membership_plans set gym_id = club
      where gym_id = legacy and id = pass and type = 'per_visit'
  ), moved_member as (
    update public.memberships set gym_id = club
      where gym_id = legacy and member_id = demo_member and plan_id = pass
        and id = 'd1000000-0000-4000-8000-000000000002'
  ), moved_visits as (
    update public.check_ins set gym_id = club
      where gym_id = legacy and member_id = demo_member
  )
  update public.audit_log set gym_id = club
    where gym_id = legacy and target_member_id = demo_member;

  -- Remove only the retired fixtures. Any other references block gym deletion.
  delete from public.gym_staff where gym_id = legacy
    and user_id = 'a1000000-0000-4000-8000-000000000003' and role = 'owner';
  delete from public.nfc_tags where gym_id = legacy
    and id = 'f1000000-0000-4000-8000-000000000002' and not is_active;
  delete from public.membership_plans where gym_id = legacy
    and id = 'c1000000-0000-4000-8000-000000000003' and type = 'monthly';
  delete from public.gyms where id = legacy;
end;
$$;

-- Keep the gym UUID for NFC payloads and existing foreign keys.
create unique index gyms_single_location on public.gyms ((true));
alter table public.gyms drop column join_code;
