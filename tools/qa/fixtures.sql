-- Disposable GymTaraQA project only. A second import deliberately fails.
begin;
create temporary table members as
select ('b0000000-0000-4000-8000-'||lpad(i::text,12,'0'))::uuid as id, i
from generate_series(1,100) i;
insert into auth.users (id,email,email_confirmed_at,role,aud,instance_id,encrypted_password,
  confirmation_token,recovery_token,email_change,email_change_token_new,raw_app_meta_data,raw_user_meta_data,created_at,updated_at)
select id,'load'||i||'@gymtara.example',now(),'authenticated','authenticated',
  '00000000-0000-0000-0000-000000000000',(select extensions.crypt(:'password',extensions.gen_salt('bf',10))),
  '','','','','{"provider":"email","providers":["email"]}','{}',now(),now() from members;
insert into auth.identities(provider_id,user_id,identity_data,provider,created_at,updated_at)
select id::text,id,jsonb_build_object('sub',id,'email','load'||i||'@gymtara.example','email_verified',true),
  'email',now(),now() from members;
update public.profiles p set username='load'||m.i,age_confirmed_at=now(),consent_at=now(),consent_version='v1'
from members m where p.id=m.id;
insert into public.memberships(id,member_id,gym_id,plan_id,status,visits_remaining)
select m.id,m.id,p.gym_id,p.id,'active',8 from members m cross join public.membership_plans p
where p.id='c1000000-0000-4000-8000-000000000004';
insert into public.check_ins(member_id,gym_id,checked_in_at,source,counts_as_visit)
select id,'ae608191-14f5-48c6-ba3e-0caf44a80a0f',now()-n*interval '2 days','manual',true
from members cross join generate_series(1,180) n;
insert into public.payments(membership_id,provider,amount_centavos,status,paid_at,recorded_by)
select id,'cash',80000,'paid',now()-n*interval '20 days','a1000000-0000-4000-8000-000000000002'
from members cross join generate_series(0,17) n;
insert into public.nfc_tags(id,gym_id,label,token_hash)
values ('f0000000-0000-4000-8000-000000000001','ae608191-14f5-48c6-ba3e-0caf44a80a0f','QA',encode(sha256(convert_to(repeat('a',64),'UTF8')),'hex'));
commit;
analyze public.check_ins;
analyze public.memberships;
analyze public.payments;
