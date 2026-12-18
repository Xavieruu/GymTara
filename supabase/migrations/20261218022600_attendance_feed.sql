-- Expose the same limited identity as the directory, never contact or payment details.
create function public.recent_attendance()
returns table(id uuid, checked_in_at timestamptz, source text, counts_as_visit boolean, display_name text)
language sql stable security definer set search_path='' as $$
  select c.id,c.checked_in_at,c.source,c.counts_as_visit,
    coalesce('@'||p.username,nullif(btrim(p.full_name),''),'Member #'||upper(left(m.id::text,4)||right(m.id::text,4)))
  from public.gym_staff s join public.check_ins c on c.gym_id=s.gym_id
  join public.profiles p on p.id=c.member_id
  join public.memberships m on m.member_id=c.member_id and m.gym_id=c.gym_id
  where s.user_id=(select auth.uid())
  order by c.checked_in_at desc,c.id desc limit 10;
$$;
revoke all on function public.recent_attendance() from public,anon;
grant execute on function public.recent_attendance() to authenticated;
