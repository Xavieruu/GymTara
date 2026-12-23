create table private.entrance_codes (
  tag_id uuid not null references public.nfc_tags on delete cascade,
  token_hash text not null,
  expires_at timestamptz not null,
  primary key(tag_id,token_hash)
);
alter table private.entrance_codes enable row level security;
revoke all on private.entrance_codes from public,anon,authenticated;

create schema entrance;
revoke all on schema entrance from public,anon;
grant usage on schema entrance to authenticated;
create function entrance.issue(target uuid) returns text
language plpgsql security definer set search_path='' as $$
declare club uuid := private.owner_gym();
  secret text;
begin
  perform from public.nfc_tags where id=target and gym_id=club and is_active for share;
  if not found then raise insufficient_privilege; end if;
  delete from private.entrance_codes where expires_at<=clock_timestamp();
  secret := encode(extensions.gen_random_bytes(32),'hex');
  insert into private.entrance_codes(tag_id,token_hash,expires_at)
    values(target,encode(sha256(convert_to(secret,'UTF8')),'hex'),clock_timestamp()+interval '60 seconds');
  return 'gymtara:v1:'||club||':'||target||':'||secret;
end;
$$;
create function public.rotating_qr(target uuid) returns text
language sql security invoker set search_path='' as $$ select entrance.issue(target) $$;
revoke all on function entrance.issue(uuid),public.rotating_qr(uuid) from public,anon,service_role;
grant execute on function entrance.issue(uuid),public.rotating_qr(uuid) to authenticated;

-- Match temporary digests only on QR requests. Keep static tags and printed codes valid.
create or replace function public.perform_check_in(person uuid, club uuid, tag uuid, digest text, method text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  recent timestamptz[];
  stamp timestamptz;
begin
  perform from auth.users where id=$1 for key share;
  if not found then return jsonb_build_object('ok',false,'status','not_enrolled'); end if;
  insert into private.entry_limits(person) values($1) on conflict do nothing;
  select l.attempts into recent from private.entry_limits l where l.person=$1 for update;
  stamp := clock_timestamp();
  recent := array(select t from unnest(recent) t where t > stamp - interval '60 seconds');
  if cardinality(recent)>=20 then
    return jsonb_build_object('ok',false,'status','rate_limited');
  end if;
  update private.entry_limits l set attempts=array_append(recent,stamp) where l.person=$1;
  if method is null or method not in ('nfc','qr') then
    return jsonb_build_object('ok',false,'status','invalid_tag');
  end if;
  perform from public.nfc_tags where gym_id=club and id=tag and is_active and (
    token_hash=digest or (method='qr' and exists (
      select from private.entrance_codes c where c.tag_id=tag and c.token_hash=digest
        and c.expires_at>clock_timestamp()
    ))
  ) for share;
  if not found then return jsonb_build_object('ok',false,'status','invalid_tag'); end if;

  return private.record_entry(person,club,tag,method);
end;
$$;
