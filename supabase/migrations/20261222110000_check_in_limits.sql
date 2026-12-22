create table private.entry_limits (
  person uuid primary key references auth.users on delete cascade,
  attempts timestamptz[] not null default '{}'
);
alter table private.entry_limits enable row level security;
revoke all on private.entry_limits from public,anon,authenticated;

-- Preserve the existing service-only grant. Serialize both sources per user.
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
  perform from public.nfc_tags where gym_id=club and id=tag and token_hash=digest and is_active for share;
  if not found then return jsonb_build_object('ok',false,'status','invalid_tag'); end if;

  return private.record_entry(person,club,tag,method);
end;
$$;
