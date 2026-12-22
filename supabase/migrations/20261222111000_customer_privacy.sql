create schema customer_privacy;
revoke all on schema customer_privacy from public,anon;
grant usage on schema customer_privacy to authenticated;

-- Monthly totals only. No member, actor, receipt or exact event identifiers.
create table private.closed_account_totals (
  period date not null,
  category text not null,
  events bigint not null,
  centavos bigint not null,
  primary key(period,category)
);
alter table private.closed_account_totals enable row level security;
revoke all on private.closed_account_totals from public,anon,authenticated;

create function customer_privacy.export_data() returns jsonb
language plpgsql security definer set search_path='' as $$
declare person uuid := auth.uid();
begin
  if not exists(select from auth.sessions where user_id=person
      and id=(auth.jwt()->>'session_id')::uuid and (not_after is null or not_after>now()))
    or exists(select from public.gym_staff where user_id=person)
    then raise insufficient_privilege; end if;
  return jsonb_build_object(
    'exported_at',now(),
    'profile',(select to_jsonb(x) from (
      select p.id,u.email,p.username,p.full_name,p.phone,p.phone_verified,p.created_at,
        p.age_confirmed_at,p.consent_version,p.consent_at
      from public.profiles p join auth.users u on u.id=p.id where p.id=person
    ) x),
    'providers',array(select provider from auth.identities where user_id=person),
    'memberships',array(select to_jsonb(x) from (
      select m.id,g.name gym,m.status,m.valid_until,m.visits_remaining,
        m.archived_from,pl.name plan,pl.type,pl.price_centavos
      from public.memberships m join public.gyms g on g.id=m.gym_id
      left join public.membership_plans pl on pl.id=m.plan_id where m.member_id=person
    ) x),
    'payments',array(select to_jsonb(x) from (
      select p.id,p.membership_id,p.provider,p.status,p.amount_centavos,p.paid_at
      from public.payments p join public.memberships m on m.id=p.membership_id
      where m.member_id=person order by p.paid_at
    ) x),
    'attendance',array(select to_jsonb(x) from (
      select checked_in_at,source,counts_as_visit from public.check_ins
      where member_id=person order by checked_in_at
    ) x),
    'audit',array(select to_jsonb(x) from (
      select action,created_at from public.audit_log where target_member_id=person order by created_at
    ) x)
  );
end;
$$;

create function customer_privacy.close_account(expected_id uuid, confirmation text)
returns text language plpgsql security definer set search_path='' as $$
declare person uuid := auth.uid();
begin
  if person is null or expected_id is distinct from person or confirmation is distinct from 'DELETE'
    then raise insufficient_privilege; end if;
  perform from auth.users where id=person for update;
  if not found then raise insufficient_privilege; end if;
  perform from auth.sessions where user_id=person and id=(auth.jwt()->>'session_id')::uuid
    and created_at>=clock_timestamp()-interval '10 minutes'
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

create function public.export_my_data() returns jsonb language sql security invoker set search_path=''
  as $$ select customer_privacy.export_data() $$;
create function public.delete_my_account(expected_id uuid, confirmation text) returns text
  language sql security invoker set search_path=''
  as $$ select customer_privacy.close_account(expected_id,confirmation) $$;
revoke all on function customer_privacy.export_data(),customer_privacy.close_account(uuid,text),
  public.export_my_data(),public.delete_my_account(uuid,text) from public,anon,service_role;
grant execute on function customer_privacy.export_data(),customer_privacy.close_account(uuid,text),
  public.export_my_data(),public.delete_my_account(uuid,text) to authenticated;
