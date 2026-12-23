-- Match the existing one-billable-visit index and server entry rule.
create or replace function public.staff_members()
returns table (membership_id uuid, full_name text, username text, status text, last_visit timestamptz)
language plpgsql stable security definer set search_path='' as $$
begin
  if not exists (select from public.gym_staff where user_id=auth.uid()) then
    raise insufficient_privilege;
  end if;
  return query
    select m.id, nullif(btrim(p.full_name),''), p.username,
      case when m.status='active' and (m.valid_until<now() or (m.visits_remaining=0 and not exists (
        select from public.check_ins c
        where c.member_id=m.member_id and c.gym_id=m.gym_id and c.counts_as_visit
          and (c.checked_in_at at time zone 'Asia/Manila')::date =
              (statement_timestamp() at time zone 'Asia/Manila')::date
          and c.checked_in_at <= statement_timestamp()
      )))
        then 'expired' else m.status end,
      (select max(c.checked_in_at) from public.check_ins c
       where c.member_id=m.member_id and c.gym_id=m.gym_id)
    from public.memberships m join public.profiles p on p.id=m.member_id
    join public.gym_staff s on s.gym_id=m.gym_id and s.user_id=auth.uid()
    where not exists (select from public.gym_staff assigned where assigned.user_id=m.member_id)
    order by (m.status='pending') desc, coalesce(p.full_name,p.username), m.id;
end;
$$;

-- Display references only. Authorization and mutations always use the full ID.
create or replace function public.member_dashboard() returns jsonb
language sql stable security invoker set search_path='' as $$
  select public.member_home() || jsonb_build_object('code',upper(left(m.id::text,4)||right(m.id::text,4)),
    'return_today',m.status='active' and m.visits_remaining is not null and exists (
        select from public.check_ins c
        where c.member_id=m.member_id and c.gym_id=m.gym_id and c.counts_as_visit
          and (c.checked_in_at at time zone 'Asia/Manila')::date =
              (statement_timestamp() at time zone 'Asia/Manila')::date
          and c.checked_in_at <= statement_timestamp()
      ),
    'payments',coalesce((select jsonb_agg(jsonb_build_object(
      'receipt',upper(right(id::text,8)),'provider',provider,
      'amount',amount_centavos,'status',status,'paid_at',paid_at) order by paid_at desc nulls last,id)
      from public.payments where membership_id=m.id),'[]'::jsonb))
  from public.memberships m where m.member_id=(select auth.uid());
$$;
