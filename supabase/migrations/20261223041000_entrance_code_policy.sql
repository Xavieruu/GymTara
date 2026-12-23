-- Deny direct client access even if a permissive policy is added later.
-- The guarded owner routine and service check-in run as the table owner.
create policy block_direct_entrance_codes on private.entrance_codes
  as restrictive for all to anon,authenticated using (false) with check (false);
