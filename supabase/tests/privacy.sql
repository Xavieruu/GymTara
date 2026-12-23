begin;
create extension if not exists pgtap with schema extensions;
select no_plan();
select ok(bool_and(relrowsecurity),'all app tables enforce RLS')
from pg_class where relnamespace in ('public'::regnamespace,'private'::regnamespace) and relkind='r';
select ok(not bool_or(has_any_column_privilege('anon',oid,'select,insert,update') or has_table_privilege('anon',oid,'delete')),'no anonymous access')
from pg_class where relnamespace in ('public'::regnamespace,'private'::regnamespace) and relkind='r';
select ok(not bool_or(has_any_column_privilege('authenticated',oid,'insert,update') or has_table_privilege('authenticated',oid,'delete')),'protected tables are read-only')
from pg_class where relnamespace in ('public'::regnamespace,'private'::regnamespace) and relkind='r'
and relname not in ('profiles','gyms','membership_plans');
select ok(not bool_or(has_function_privilege('anon',oid,'execute')),'no anonymous definer calls')
from pg_proc where pronamespace in ('public'::regnamespace,'private'::regnamespace,'customer_privacy'::regnamespace,'entrance'::regnamespace,'gym_reports'::regnamespace) and prosecdef;
select ok(bool_and(coalesce(proconfig @> array['search_path=""'],false)),'definers pin empty search path')
from pg_proc where pronamespace in ('public'::regnamespace,'private'::regnamespace,'customer_privacy'::regnamespace,'entrance'::regnamespace,'gym_reports'::regnamespace) and prosecdef;
select ok(not has_function_privilege('anon','public.export_my_data()','execute') and
 not has_function_privilege('anon','public.account_deletion(uuid,text)','execute'),'no anonymous privacy RPCs');

insert into auth.sessions(id,user_id,created_at)
select gen_random_uuid(),id,now() from auth.users where id in
('a1000000-0000-4000-8000-000000000002','a2000000-0000-4000-8000-000000000002','a2000000-0000-4000-8000-000000000003','a1000000-0000-4000-8000-000000000001');
create function pg_temp.login(person uuid) returns void language sql as $$
  select set_config('request.jwt.claim.sub',person::text,true);
  select set_config('request.jwt.claims',json_build_object('sub',person,'session_id',id)::text,true)
  from auth.sessions where user_id=person order by created_at desc limit 1;
$$;
select pg_temp.login('a1000000-0000-4000-8000-000000000001');
set local role authenticated;
select throws_ok($$select public.account_deletion(auth.uid(),'DELETE')$$,'42501',null,'owner protected');
select throws_ok($$select public.export_my_data()$$,'42501',null,'customer export only');
reset role;
select pg_temp.login('a2000000-0000-4000-8000-000000000003');
set local role authenticated;
select is(public.account_deletion(auth.uid(),'DELETE'),'none','no unilateral deletion');
select is(public.account_deletion(auth.uid(),'request'),'pending','request submitted');
select throws_ok($$select * from public.deletion_requests()$$,'42501',null,'customer cannot list requests');
reset role;
select pg_temp.login('a1000000-0000-4000-8000-000000000001');
set local role authenticated;
select public.review_deletion(request_id,true) from public.deletion_requests();
reset role;
select pg_temp.login('a2000000-0000-4000-8000-000000000003');
set local role authenticated;
select is(public.account_deletion(auth.uid(),'DELETE'),'pending_payment','unsettled checkout blocks deletion');
reset role;
select pg_temp.login('a2000000-0000-4000-8000-000000000002');
set local role authenticated;
select public.export_my_data() as payload \gset
select is(:'payload'::jsonb#>>'{profile,id}',auth.uid()::text,'own profile');
select is(jsonb_array_length(:'payload'::jsonb->'payments'),1,'only own receipt');
select ok(:'payload' not like '%demo_paid%' and :'payload' not like '%actor_id%','no provider or staff identifiers');
select throws_ok($$select public.account_deletion(gen_random_uuid(),'DELETE')$$,'42501',null,'wrong account');
select throws_ok($$select public.account_deletion(auth.uid(),null)$$,'42501',null,'confirmation required');
select is(public.account_deletion(auth.uid(),'request'),'pending','member requests review');
select is(public.account_deletion(auth.uid(),'DELETE'),'pending','pending blocks removal');
reset role;
select request_id as ticket from private.deletion_requests where person=auth.uid() \gset
select pg_temp.login('a1000000-0000-4000-8000-000000000002');
set local role authenticated;
select throws_ok(format('select public.review_deletion(%L,true)',:'ticket'),'42501',null,'staff cannot approve');
reset role;
select pg_temp.login('a1000000-0000-4000-8000-000000000001');
set local role authenticated;
select public.review_deletion(:'ticket',false);
reset role;
select pg_temp.login('a2000000-0000-4000-8000-000000000002');
set local role authenticated;
select is(public.account_deletion(auth.uid(),'DELETE'),'declined','declined request blocked');
select is(public.account_deletion(auth.uid(),'request'),'pending','new request');
select is(public.account_deletion(auth.uid(),'cancel'),'none','member can withdraw');
select is(public.account_deletion(auth.uid(),'request'),'pending','request again');
reset role;
select pg_temp.login('a1000000-0000-4000-8000-000000000001');
set local role authenticated;
select throws_ok(format('select public.review_deletion(%L,true)',:'ticket'),'42501',null,'stale approval rejected');
select public.review_deletion(request_id,true) from public.deletion_requests();
reset role;
select pg_temp.login('a2000000-0000-4000-8000-000000000002');
update private.deletion_requests set reviewed_at=now()-interval '8 days' where person=auth.uid();
set local role authenticated;
select is(public.account_deletion(auth.uid(),'DELETE'),'expired','approval expires');
reset role;
update private.deletion_requests set reviewed_at=now() where person=auth.uid();
set local role authenticated;
select is(public.account_deletion(auth.uid(),'status'),'approved','member sees approval');
reset role;
update auth.sessions set created_at=now()-interval '11 minutes' where user_id=auth.uid();
set local role authenticated;
select is(public.account_deletion(auth.uid(),'DELETE'),'reauthenticate','old session blocked');
reset role;
update auth.sessions set created_at=now() where user_id=auth.uid();
set local role authenticated;
select is(public.account_deletion(auth.uid(),'DELETE'),'deleted','fresh session');
select throws_ok($$select public.export_my_data()$$,'42501',null,'stale JWT blocked');
reset role;
select ok(not exists(select from auth.users where id=auth.uid()) and not exists(select from auth.sessions where user_id=auth.uid())
 and not exists(select from public.profiles where id=auth.uid()) and not exists(select from public.memberships where member_id=auth.uid())
 and not exists(select from public.check_ins where member_id=auth.uid()),'account and dependencies removed');
select is((select sum(centavos) from private.closed_account_totals),80000::numeric,'only totals retained');
select ok(exists(select from public.payments where provider_ref='demo_pending_001'),'other customer unchanged');
select * from finish();
rollback;
