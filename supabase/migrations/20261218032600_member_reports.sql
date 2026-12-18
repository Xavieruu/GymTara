-- Reversible removal keeps all foreign keys and never upgrades a pending account.
alter table public.memberships add column archived_from text
  check (archived_from is null or (archived_from in ('pending','active') and status='revoked'));

create function public.manage_member(action_name text, target uuid default null,
  handle text default null, display_name text default null) returns uuid
language plpgsql security definer set search_path='' as $$
declare
  club uuid;
  person uuid;
  m public.memberships;
  new_name text := nullif(btrim(display_name),'');
begin
  select gym_id into club from public.gym_staff where user_id=auth.uid() and role='owner' for share;
  if not found then raise insufficient_privilege; end if;
  if length(new_name)>80 or new_name ~ '[[:cntrl:]]' then raise invalid_parameter_value; end if;
  if action_name='create' and target is null then
    select p.id into person from public.profiles p join auth.users u on u.id=p.id
      where lower(p.username)=lower(ltrim(btrim(handle),'@')) and u.email_confirmed_at is not null
        and p.age_confirmed_at is not null and p.consent_at is not null and p.consent_version='v1'
      for update of p;
    if not found then raise invalid_parameter_value; end if;
    insert into public.memberships(member_id,gym_id) values(person,club)
      on conflict(member_id,gym_id) do nothing returning * into m;
    if not found then raise invalid_parameter_value; end if;
    if new_name is not null then update public.profiles set full_name=new_name where id=person; end if;
  else
    select * into m from public.memberships where id=target and gym_id=club for update;
    if not found then raise insufficient_privilege; end if;
    if action_name='edit' and new_name is not null then
      update public.profiles set full_name=new_name where id=m.member_id;
    elsif action_name='archive' and m.status in ('pending','active') and not exists
      (select from public.payments where membership_id=m.id and status='pending') then
      update public.memberships set archived_from=status,status='revoked' where id=m.id;
    elsif action_name='restore' and m.status='revoked' and m.archived_from is not null then
      update public.memberships set status=archived_from,archived_from=null where id=m.id;
    else
      raise invalid_parameter_value;
    end if;
  end if;
  insert into public.audit_log(gym_id,actor_id,action,target_member_id)
    values(club,auth.uid(),'member_'||action_name,m.member_id);
  return m.id;
end;
$$;

-- Aggregate all visits before pagination. Half-open Manila intervals avoid
-- counting midnight twice, and the range can use the gym/time index.
create function public.attendance_report(period text, anchor date, page_number integer default 0)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare
  club uuid;
  start_day date;
  stop_day date;
begin
  select gym_id into club from public.gym_staff where user_id=auth.uid();
  if not found then raise insufficient_privilege; end if;
  if period is null or period not in ('day','week','month','year') or anchor is null
    or not isfinite(anchor) or page_number is null or page_number<0 then raise invalid_parameter_value; end if;
  start_day := date_trunc(period,anchor::timestamp)::date;
  stop_day := start_day + case period when 'day' then interval '1 day' when 'week' then interval '7 days'
    when 'month' then interval '1 month' else interval '1 year' end;
  return (
    with events as (
      select c.id,c.member_id,c.checked_in_at,c.source,c.counts_as_visit,
        c.checked_in_at at time zone 'Asia/Manila' as local_time
      from public.check_ins c where c.gym_id=club and c.checked_in_at>= (start_day::timestamp at time zone 'Asia/Manila')
        and c.checked_in_at < (stop_day::timestamp at time zone 'Asia/Manila')
    ), buckets as (
      select case period when 'day' then extract(hour from local_time)::integer
        when 'week' then extract(isodow from local_time)::integer
        when 'month' then extract(day from local_time)::integer
        else extract(month from local_time)::integer end as slot,count(*) as n from events group by 1
    ), entries as (
      select e.id,e.checked_in_at,e.source,e.counts_as_visit,m.id as membership_id,
        p.full_name,p.username,m.status from (
          select * from events order by checked_in_at desc,id desc limit 12 offset page_number::bigint*12
        ) e join public.memberships m on m.member_id=e.member_id and m.gym_id=club
        join public.profiles p on p.id=e.member_id
    )
    select jsonb_build_object('total',count(*),'people',count(distinct member_id),
      'billable',count(*) filter(where counts_as_visit),
      'buckets',coalesce((select jsonb_object_agg(slot,n) from buckets),'{}'::jsonb),
      'entries',coalesce((select jsonb_agg(entries order by checked_in_at desc,id desc) from entries),'[]'::jsonb))
    from events
  );
end;
$$;

create function public.member_attendance(target uuid,page_number integer default 0)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  m public.memberships;
begin
  select ms.* into m from public.memberships ms join public.gym_staff s on s.gym_id=ms.gym_id
    where ms.id=target and s.user_id=auth.uid();
  if not found then raise insufficient_privilege; end if;
  if page_number is null or page_number<0 then raise invalid_parameter_value; end if;
  insert into public.audit_log(gym_id,actor_id,action,target_member_id)
    values(m.gym_id,auth.uid(),'view_member_attendance',m.member_id);
  return (
    with events as (
      select id,checked_in_at,source,counts_as_visit from public.check_ins
      where member_id=m.member_id and gym_id=m.gym_id
    )
    select jsonb_build_object('total',count(*),'days',count(distinct (checked_in_at at time zone 'Asia/Manila')::date),
      'latest',max(checked_in_at),'archived',m.archived_from is not null,
      'entries',coalesce((select jsonb_agg(e order by checked_in_at desc,id desc) from (
        select * from events order by checked_in_at desc,id desc limit 12 offset page_number::bigint*12
      ) e),'[]'::jsonb))
    from events
  );
end;
$$;
revoke all on function public.manage_member(text,uuid,text,text),public.attendance_report(text,date,integer),
  public.member_attendance(uuid,integer) from public,anon;
grant execute on function public.manage_member(text,uuid,text,text),public.attendance_report(text,date,integer),
  public.member_attendance(uuid,integer) to authenticated;
