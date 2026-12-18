-- Staff history is available only through the audited detail function.
alter policy payments_read on public.payments using (
  membership_id in (select id from public.memberships where member_id=(select auth.uid()))
);
alter table public.memberships add column cash_revision bigint not null default 0;

create function public.staff_members()
returns table (membership_id uuid, full_name text, status text, last_visit timestamptz)
language plpgsql stable security definer set search_path='' as $$
begin
  if not exists (select from public.gym_staff where user_id=auth.uid()) then
    raise insufficient_privilege;
  end if;
  return query
    select m.id, nullif(btrim(p.full_name),''),
      case when m.status='active' and (m.valid_until<now() or m.visits_remaining=0)
        then 'expired' else m.status end,
      (select max(c.checked_in_at) from public.check_ins c
       where c.member_id=m.member_id and c.gym_id=m.gym_id)
    from public.memberships m join public.profiles p on p.id=m.member_id
    join public.gym_staff s on s.gym_id=m.gym_id and s.user_id=auth.uid()
    order by (m.status='pending') desc, p.full_name, m.id;
end;
$$;

-- Compute the preview and the actual grant with identical Manila calendar rules.
create function private.cash_offer(m public.memberships, p public.membership_plans)
returns jsonb language plpgsql stable set search_path='' as $$
declare
  reason text;
  expiry timestamptz;
  visits bigint;
  quote text;
begin
  reason := case
    when m.status='revoked' then 'Membership revoked.'
    when m.member_id=auth.uid() then 'Another staff member must record your payment.'
    when m.plan_id is null then 'The member must choose a plan first.'
    when p.is_active is not true then 'This plan is no longer available.'
    when exists(select from public.payments where membership_id=m.id and status='pending')
      then 'A payment is already in progress.'
  end;
  if reason is null then
    if p.type='monthly' then
      expiry := (((greatest(now(),m.valid_until) at time zone 'Asia/Manila'
        + interval '1 month')::date + time '23:59:59') at time zone 'Asia/Manila');
    else
      visits := coalesce(m.visits_remaining,0)::bigint + p.visits_included;
      if visits>2147483647 then reason := 'Visit balance limit reached.'; end if;
    end if;
    -- Bind a retry to this actor, state, offer and grant. Auth is checked separately.
    if reason is null then
      quote := encode(sha256(convert_to(jsonb_build_array(auth.uid(),m.id,m.cash_revision,
        m.status,p.id,p.name,p.price_centavos,p.visits_included,visits,extract(epoch from expiry))::text,
        'UTF8')),'hex');
    end if;
  end if;
  return jsonb_build_object('quote',quote,'reason',reason,'plan',p.name,
    'amount',p.price_centavos,'added_visits',p.visits_included,'new_visits',visits,
    'new_expiry',expiry,'expiry',m.valid_until,'visits',m.visits_remaining,'status',m.status);
end;
$$;
revoke all on function private.cash_offer(public.memberships,public.membership_plans) from public,anon,authenticated;

create function public.get_member_detail(target uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare
  m public.memberships;
  p public.membership_plans;
begin
  select ms.* into m from public.memberships ms join public.gym_staff s on s.gym_id=ms.gym_id
    where ms.id=target and s.user_id=auth.uid();
  if not found then raise insufficient_privilege; end if;
  insert into public.audit_log(gym_id,actor_id,action,target_member_id)
    values(m.gym_id,auth.uid(),'view_member_detail',m.member_id);
  select * into p from public.membership_plans where id=m.plan_id and gym_id=m.gym_id;
  return private.cash_offer(m,p) || jsonb_build_object(
    'email',(select email from auth.users where id=m.member_id),
    'payments',coalesce((select jsonb_agg(jsonb_build_object('id',id,'provider',provider,
      'amount',amount_centavos,'status',status,'paid_at',paid_at) order by paid_at desc nulls last,id)
      from public.payments where membership_id=m.id),'[]'::jsonb));
end;
$$;

create function public.record_cash(target uuid, confirmation text) returns uuid
language plpgsql security definer set search_path='' as $$
declare
  m public.memberships;
  p public.membership_plans;
  offer jsonb;
  receipt uuid;
begin
  select ms.* into m from public.memberships ms join public.gym_staff s on s.gym_id=ms.gym_id
    where ms.id=target and s.user_id=auth.uid() for update of ms for share of s;
  if not found then raise insufficient_privilege; end if;
  select id into receipt from public.payments where membership_id=target and provider='cash'
    and provider_ref=confirmation and recorded_by=auth.uid() and status='paid';
  if found then return receipt; end if;

  select * into p from public.membership_plans where id=m.plan_id and gym_id=m.gym_id for share;
  offer := private.cash_offer(m,p);
  if confirmation is null or confirmation is distinct from (offer->>'quote') then
    raise invalid_parameter_value using message='Review current membership before recording cash';
  end if;
  insert into public.payments(membership_id,provider,provider_ref,amount_centavos,status,paid_at,recorded_by)
    values(m.id,'cash',confirmation,p.price_centavos,'paid',now(),auth.uid()) returning id into receipt;
  update public.memberships set status='active', valid_until=(offer->>'new_expiry')::timestamptz,
    visits_remaining=(offer->>'new_visits')::integer, cash_revision=cash_revision+1 where id=m.id;
  insert into public.audit_log(gym_id,actor_id,action,target_member_id)
    values(m.gym_id,auth.uid(),'cash_payment',m.member_id);
  return receipt;
end;
$$;

-- The member app receives only its own history, including for staff who also train.
create function public.member_dashboard() returns jsonb
language sql stable security invoker set search_path='' as $$
  select public.member_home() || jsonb_build_object('code',upper(left(m.id::text,8)),
    'payments',coalesce((select jsonb_agg(jsonb_build_object('provider',provider,
      'amount',amount_centavos,'status',status,'paid_at',paid_at) order by paid_at desc nulls last,id)
      from public.payments where membership_id=m.id),'[]'::jsonb))
  from public.memberships m where m.member_id=(select auth.uid());
$$;
revoke all on function public.staff_members(), public.get_member_detail(uuid),
  public.record_cash(uuid,text), public.member_dashboard() from public, anon;
grant execute on function public.staff_members(), public.get_member_detail(uuid),
  public.record_cash(uuid,text), public.member_dashboard() to authenticated;
