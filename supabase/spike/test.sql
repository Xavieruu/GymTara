begin;
do $$
declare
  client text;
begin
  if not (select relrowsecurity from pg_class where oid = 'nfc_spike.check_ins'::regclass)
  then raise exception 'RLS disabled'; end if;
  foreach client in array array['anon', 'authenticated'] loop
    if has_table_privilege(client, 'nfc_spike.check_ins', 'select, insert, update, delete')
       or has_function_privilege(client, 'public.record_spike(uuid,uuid)', 'execute')
    then raise exception 'Unexpected privileges for %', client; end if;
  end loop;
end $$;
set local role service_role;
select public.record_spike('11111111-1111-4111-8111-111111111111',
                           '22222222-2222-4222-8222-222222222222') as receipt \gset
reset role;
select 1 / count(*) from nfc_spike.check_ins where id = :'receipt'
  and gym_id = '11111111-1111-4111-8111-111111111111'
  and tag_id = '22222222-2222-4222-8222-222222222222';
rollback;
