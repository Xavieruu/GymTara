create table private.deletion_requests (
  request_id uuid primary key default gen_random_uuid(),
  person uuid unique not null references auth.users on delete cascade,
  gym_id uuid not null references public.gyms,
  requested_at timestamptz not null default now(),
  decision boolean,
  reviewed_at timestamptz,
  reviewer uuid,
  check (reviewer is distinct from person)
);
alter table private.deletion_requests enable row level security;
revoke all on private.deletion_requests from public,anon,authenticated;

create function customer_privacy.requests()
returns table(request_id uuid,account text,requested_at timestamptz)
language plpgsql security definer set search_path='' as $$
declare club uuid := private.owner_gym();
begin
  return query select r.request_id,coalesce(p.username,u.email,'Unregistered'),r.requested_at
    from private.deletion_requests r join auth.users u on u.id=r.person
    join public.profiles p on p.id=r.person
    where r.gym_id=club and r.decision is null order by r.requested_at;
end;
$$;

create function customer_privacy.review(target uuid, approve boolean)
returns void language plpgsql security definer set search_path='' as $$
declare club uuid := private.owner_gym();
begin
  update private.deletion_requests set decision=approve,reviewed_at=now(),reviewer=auth.uid()
    where request_id=target and gym_id=club and decision is null and approve is not null
      and person<>auth.uid();
  if not found then raise insufficient_privilege; end if;
end;
$$;
create function customer_privacy.close_account(expected_id uuid, confirmation text)
returns text language plpgsql security definer set search_path='' as $$
declare
  person uuid := auth.uid();
  club constant uuid := 'ae608191-14f5-48c6-ba3e-0caf44a80a0f';
  request private.deletion_requests;
  state text;

begin
  if person is null or expected_id is distinct from person or confirmation is null or confirmation not in ('status','request','cancel','DELETE')
    then raise insufficient_privilege; end if;
  perform from auth.users where id=person for update;
  if not found then raise insufficient_privilege; end if;
  perform from auth.sessions where user_id=person and id=(auth.jwt()->>'session_id')::uuid
    and (confirmation <> 'DELETE' or created_at>=clock_timestamp()-interval '10 minutes')
    and (not_after is null or not_after>clock_timestamp()) for update;
  if not found then return 'reauthenticate'; end if;
  perform from public.profiles where id=person for update;
  if not found or exists(select from public.gym_staff where user_id=person)
    or exists(select from private.staff_events where actor_id=person or target_id=person)
    or exists(select from private.staff_invitations where invited_by=person)
    or exists(select from public.audit_log where actor_id=person)
    or exists(select from public.payments where recorded_by=person)
    then raise insufficient_privilege; end if;

  perform from public.memberships where member_id=person for update;
  if exists(select from public.memberships where member_id=person and gym_id<>club)
    then raise insufficient_privilege; end if;
  select * into request from private.deletion_requests r where r.person=$1 for update;
  state := case
    when request.request_id is null then 'none'
    when request.decision is null then 'pending'
    when not request.decision then 'declined'
    when request.reviewed_at < clock_timestamp()-interval '7 days' or not exists(
      select from public.gym_staff where gym_id=club and user_id=request.reviewer and role='owner'
    ) then 'expired'
    else 'approved' end;
  if confirmation='status' then return state; end if;
  if confirmation='cancel' then
    delete from private.deletion_requests r where r.person=$1;
    return 'none';
  end if;
  if confirmation='request' then
    if state in ('pending','approved') then return state; end if;
    delete from private.deletion_requests r where r.person=$1;
    insert into private.deletion_requests(person,gym_id) values($1,club);
    return 'pending';
  end if;
  if state<>'approved' then return state; end if;
  if exists(select from public.payments p join public.memberships m on m.id=p.membership_id
    where m.member_id=person and p.status='pending') then return 'pending_payment'; end if;

  insert into private.closed_account_totals as t
    select date_trunc('month',coalesce(p.paid_at,now()) at time zone 'Asia/Manila')::date,
      'payment/'||p.provider||'/'||p.status,count(*),sum(p.amount_centavos)
    from public.payments p join public.memberships m on m.id=p.membership_id
    where m.member_id=person group by 1,2 order by 1,2
    on conflict(period,category) do update set events=t.events+excluded.events,centavos=t.centavos+excluded.centavos;
  insert into private.closed_account_totals as t
    select date_trunc('month',created_at at time zone 'Asia/Manila')::date,
      'audit',count(*),0 from public.audit_log where target_member_id=person group by 1 order by 1
    on conflict(period,category) do update set events=t.events+excluded.events;

  delete from public.audit_log where target_member_id=person;
  delete from public.check_ins where member_id=person;
  delete from public.payments p using public.memberships m where m.id=p.membership_id and m.member_id=person;
  delete from public.memberships where member_id=person;
  delete from auth.users where id=person;
  if not found then raise insufficient_privilege; end if;
  return 'deleted';
end;
$$;

create function public.account_deletion(expected_id uuid, confirmation text)
returns text language sql security invoker set search_path=''
  as $$ select customer_privacy.close_account(expected_id,confirmation) $$;
create function public.deletion_requests()
returns table(request_id uuid,account text,requested_at timestamptz)
language sql security invoker set search_path='' as $$ select * from customer_privacy.requests() $$;
create function public.review_deletion(target uuid, approve boolean)
returns void language sql security invoker set search_path=''
  as $$ select customer_privacy.review(target,approve) $$;
revoke all on function public.account_deletion(uuid,text),public.deletion_requests(),public.review_deletion(uuid,boolean),
  customer_privacy.close_account(uuid,text),customer_privacy.requests(),customer_privacy.review(uuid,boolean)
  from public,anon,service_role;
grant execute on function public.account_deletion(uuid,text),public.deletion_requests(),public.review_deletion(uuid,boolean),
  customer_privacy.close_account(uuid,text),customer_privacy.requests(),customer_privacy.review(uuid,boolean)
  to authenticated;
