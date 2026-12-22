begin;
create extension if not exists pgtap with schema extensions;
select no_plan();
select 'a1000000-0000-4000-8000-000000000004'::uuid as person \gset
set local role service_role;
select is(count(*),20::bigint,'first twenty attempts reach tag validation')
from generate_series(1,20) i where public.perform_check_in(:'person',gen_random_uuid(),gen_random_uuid(),'bad','qr')->>'status'='invalid_tag';
select is(public.perform_check_in(:'person',null,null,'bad','nfc')->>'status','rate_limited','switching methods cannot bypass limit');
select is(public.perform_check_in('a2000000-0000-4000-8000-000000000001',null,null,'bad','qr')->>'status','invalid_tag','independent account');
reset role;
update private.entry_limits set attempts=array_fill(now()-interval '61 seconds',array[20]) where person=:'person';
select is(public.perform_check_in(:'person',null,null,'bad','qr')->>'status','invalid_tag','window clears');
select * from finish();
rollback;
