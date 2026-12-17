create function public.accept_onboarding(confirmed_18 boolean, accepted boolean, notice_version text)
returns void language plpgsql security definer set search_path = '' as $$
declare
  caller uuid := auth.uid();
begin
  if caller is null or not exists (
    select 1 from auth.users where id = caller and email_confirmed_at is not null
  ) then
    raise insufficient_privilege using message = 'Verified email required';
  end if;
  if confirmed_18 is not true or accepted is not true or notice_version is distinct from 'v1' then
    raise invalid_parameter_value using message = 'Confirm age and accept the current notice';
  end if;
  update public.profiles set
    age_confirmed_at = coalesce(age_confirmed_at, now()),
    consent_at = case when consent_version = notice_version then coalesce(consent_at, now()) else now() end,
    consent_version = notice_version
  where id = caller;
  if not found then raise exception 'Profile missing'; end if;
end;
$$;
revoke all on function public.accept_onboarding(boolean, boolean, text) from public, anon;
grant execute on function public.accept_onboarding(boolean, boolean, text) to authenticated;
