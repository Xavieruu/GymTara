-- Display references only. Authorization and mutations always use the full ID.
create or replace function public.member_dashboard() returns jsonb
language sql stable security invoker set search_path='' as $$
  select public.member_home() || jsonb_build_object('code',upper(left(m.id::text,4)||right(m.id::text,4)),
    'payments',coalesce((select jsonb_agg(jsonb_build_object(
      'receipt',upper(right(id::text,8)),'provider',provider,
      'amount',amount_centavos,'status',status,'paid_at',paid_at) order by paid_at desc nulls last,id)
      from public.payments where membership_id=m.id),'[]'::jsonb))
  from public.memberships m where m.member_id=(select auth.uid());
$$;
