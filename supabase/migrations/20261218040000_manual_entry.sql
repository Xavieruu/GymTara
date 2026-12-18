-- Only the two guarded entry points below can reach the shared visit ledger.
create function private.record_entry(person uuid, club uuid, tag uuid, method text)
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
revoke all on function private.record_entry(uuid,uuid,uuid,text) from public,anon,authenticated,service_role;

-- Keep the existing service-only grants and NFC/QR validation.
create or replace function public.perform_check_in(person uuid, club uuid, tag uuid, digest text, method text)
returns jsonb language plpgsql security definer set search_path='' as $$
begin
  if method is null or method not in ('nfc','qr') then
    return jsonb_build_object('ok',false,'status','invalid_tag');
  end if;
  perform from public.nfc_tags where gym_id=club and id=tag and token_hash=digest and is_active for share;
  if not found then return jsonb_build_object('ok',false,'status','invalid_tag'); end if;

  return private.record_entry(person,club,tag,method);
end;
$$;

create function public.manual_check_in(target uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  staff uuid := auth.uid();
  club uuid;
  person uuid;
  entry jsonb;
begin
  select s.gym_id,m.member_id into club,person from public.gym_staff s
    join public.memberships m on m.gym_id=s.gym_id
    where s.user_id=staff and m.id=target for share of s;
  if not found then raise insufficient_privilege; end if;

  entry := private.record_entry(person,club,null,'manual');
  if entry->>'status' in ('checked_in','return_visit') then
    insert into public.audit_log(gym_id,actor_id,action,target_member_id)
      values(club,staff,'manual_check_in',person);
  end if;
  return entry;
end;
$$;
revoke all on function public.manual_check_in(uuid) from public,anon;
grant execute on function public.manual_check_in(uuid) to authenticated;
