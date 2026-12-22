revoke execute on function public.delete_my_account(uuid,text),
  customer_privacy.close_account(uuid,text) from authenticated,public,anon,service_role;
drop function public.delete_my_account(uuid,text);
drop function customer_privacy.close_account(uuid,text);
