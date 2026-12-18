-- Only server processes see the session URL. Existing client SELECT grants
-- enumerate the payment summary columns explicitly.
alter table public.payments
  add column checkout_url text,
  add column checkout_started_at timestamptz,
  add column checkout_plan_id uuid references public.membership_plans(id),
  add column checkout_visits integer check (checkout_visits > 0);
create index payments_checkout_plan_idx on public.payments(checkout_plan_id)
  where checkout_plan_id is not null;
create unique index payments_one_pending_idx on public.payments(membership_id)
  where status='pending';

-- PostgREST service calls have no member JWT. The Edge Function validates the
-- bearer with Auth and passes only the resulting identity to this RPC.
create function public.reserve_checkout(buyer uuid, requested_plan uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare
  m public.memberships;
  p public.membership_plans;
  pending public.payments;
  payment uuid := gen_random_uuid();
begin
  if not exists (select from auth.users u join public.profiles pr on pr.id=u.id
    where u.id=buyer and u.email_confirmed_at is not null and pr.age_confirmed_at is not null
    and pr.consent_at is not null and pr.consent_version='v1') then
    raise insufficient_privilege;
  end if;
  select * into m from public.memberships
    where member_id=buyer and status='pending' and plan_id=requested_plan for update;
  if not found then raise invalid_parameter_value using message='Review your membership'; end if;

  select * into pending from public.payments where membership_id=m.id and status='pending' for update;
  if found then
    if pending.checkout_url is not null and pending.checkout_plan_id=requested_plan then
      return jsonb_build_object('id',pending.id,'checkout_url',pending.checkout_url);
    end if;
    -- Only an unpublished reservation can be reclaimed after a worker crash.
    if pending.checkout_started_at is null or pending.checkout_started_at > now()-interval '2 minutes'
        or pending.provider_ref is distinct from 'starting:'||pending.id::text then
      raise invalid_parameter_value using message='Payment already in progress';
    end if;
    update public.payments set status='failed' where id=pending.id;
  end if;

  select * into p from public.membership_plans
    where id=requested_plan and gym_id=m.gym_id and is_active and price_centavos>0 for share;
  if not found then raise invalid_parameter_value using message='Plan unavailable'; end if;
  insert into public.payments(id,membership_id,provider,provider_ref,amount_centavos,
    checkout_started_at,checkout_plan_id,checkout_visits)
    values(payment,m.id,'paymongo','starting:'||payment::text,p.price_centavos,now(),p.id,p.visits_included);
  return jsonb_build_object('id',payment,'amount',p.price_centavos,'name',p.name);
end;
$$;

create function public.set_checkout_result(payment uuid, session_ref text, hosted_url text)
returns void language plpgsql security invoker set search_path='' as $$
begin
  if (session_ref is null) <> (hosted_url is null)
    or session_ref !~ '^cs_[A-Za-z0-9_-]+$'
    or hosted_url !~ '^https://checkout[.]paymongo[.]com/' then
    raise invalid_parameter_value using message='Invalid checkout response';
  end if;
  update public.payments set
    status=case when session_ref is null then 'failed' else 'pending' end,
    provider_ref=coalesce(session_ref,provider_ref),checkout_url=hosted_url
  where id=payment and provider='paymongo' and status='pending'
    and provider_ref='starting:'||payment::text and checkout_url is null;
  if not found then raise invalid_parameter_value using message='Reservation no longer open'; end if;
end;
$$;

revoke all on function public.reserve_checkout(uuid,uuid),public.set_checkout_result(uuid,text,text)
  from public,anon,authenticated;
grant execute on function public.reserve_checkout(uuid,uuid),public.set_checkout_result(uuid,text,text)
  to service_role;
