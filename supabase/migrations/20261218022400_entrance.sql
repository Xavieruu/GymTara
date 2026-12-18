create function public.register_nfc_tag(tag_label text) returns text
language plpgsql security definer set search_path='' as $$
declare
  club uuid;
  tag uuid := gen_random_uuid();
  secret text;
begin
  select gym_id into club from public.gym_staff where user_id=auth.uid() and role='owner' for share;
  if not found then raise insufficient_privilege; end if;
  if tag_label is null or length(btrim(tag_label)) not between 1 and 60 then
    raise invalid_parameter_value using message='Enter a tag label';
  end if;
  secret := encode(extensions.gen_random_bytes(32),'hex');
  insert into public.nfc_tags(id,gym_id,label,token_hash)
    values(tag,club,btrim(tag_label),encode(sha256(convert_to(secret,'UTF8')),'hex'));
  return 'gymtara:v1:'||club||':'||tag||':'||secret;
end;
$$;
create function public.deactivate_nfc_tag(target uuid) returns void
language plpgsql security definer set search_path='' as $$
begin
  update public.nfc_tags t set is_active=false where t.id=target and exists (
    select from public.gym_staff s where s.gym_id=t.gym_id and s.user_id=auth.uid() and s.role='owner'
  );
  if not found then raise insufficient_privilege; end if;
end;
$$;
revoke all on function public.register_nfc_tag(text), public.deactivate_nfc_tag(uuid) from public,anon;
grant execute on function public.register_nfc_tag(text), public.deactivate_nfc_tag(uuid) to authenticated;

-- Called only by the Edge Function after validating the member JWT and hashing
-- the token. No caller-supplied time, visit count or billing decision.
create function public.perform_check_in(person uuid, club uuid, tag uuid, digest text, method text)
returns jsonb language plpgsql security invoker set search_path='' as $$
declare
  m public.memberships;
  entry public.check_ins;
  tapped timestamptz;
  midnight timestamptz;
  returning_today boolean := false;
  debit boolean := false;
  result text;
begin
  if method is null or method not in ('nfc','qr') then
    return jsonb_build_object('ok',false,'status','invalid_tag');
  end if;
  perform from public.nfc_tags where gym_id=club and id=tag and token_hash=digest and is_active for share;
  if not found then return jsonb_build_object('ok',false,'status','invalid_tag'); end if;

  -- Serialize every tap, payment and balance update for this membership.
  select * into m from public.memberships where member_id=person and gym_id=club for update;
  if not found then return jsonb_build_object('ok',false,'status','not_enrolled'); end if;
  if m.status<>'active' then return jsonb_build_object('ok',false,'status',m.status); end if;
  tapped := clock_timestamp();
  if m.valid_until < tapped then
    return jsonb_build_object('ok',false,'status','expired','valid_until',m.valid_until);
  end if;
  select * into entry from public.check_ins where member_id=person and gym_id=club
    and checked_in_at > tapped - interval '60 seconds' and checked_in_at<=tapped
    order by checked_in_at desc limit 1;
  if found then
    result := 'duplicate';
  else
    if m.visits_remaining is not null then
      midnight := date_trunc('day',tapped,'Asia/Manila');
      select exists(select from public.check_ins where member_id=person and gym_id=club
        and checked_in_at>=midnight and checked_in_at<=tapped and counts_as_visit)
        into returning_today;
      if not returning_today then
        if m.visits_remaining=0 then return jsonb_build_object('ok',false,'status','no_visits'); end if;
        update public.memberships set visits_remaining=visits_remaining-1 where id=m.id
          returning visits_remaining into m.visits_remaining;
        debit := true;
      end if;
    end if;
    insert into public.check_ins(member_id,gym_id,tag_id,checked_in_at,source,counts_as_visit)
      values(person,club,tag,tapped,method,debit) returning * into entry;
    result := case when returning_today then 'return_visit' else 'checked_in' end;
  end if;
  return jsonb_build_object('ok',true,'status',result,'id',entry.id,'checked_in_at',entry.checked_in_at,
    'counts_as_visit',entry.counts_as_visit,'visits_remaining',m.visits_remaining,'valid_until',m.valid_until);
end;
$$;
revoke all on function public.perform_check_in(uuid,uuid,uuid,text,text) from public,anon,authenticated;
grant execute on function public.perform_check_in(uuid,uuid,uuid,text,text) to service_role;
