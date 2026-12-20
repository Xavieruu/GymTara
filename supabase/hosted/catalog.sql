-- Only the single gym and its catalog. No local accounts, permissions or visits.
begin;
insert into public.gyms (id, name, address) values
  ('ae608191-14f5-48c6-ba3e-0caf44a80a0f', 'Silog Strength Club', 'Demo Arcade, Quezon City')
on conflict (id) do nothing;
-- Fictional prices in centavos. These rows never call a payment provider.
insert into public.membership_plans (id, gym_id, name, type, price_centavos, visits_included) values
  ('c1000000-0000-4000-8000-000000000001', 'ae608191-14f5-48c6-ba3e-0caf44a80a0f', 'Monthly Unlimited', 'monthly', 85000, null),
  ('c1000000-0000-4000-8000-000000000002', 'ae608191-14f5-48c6-ba3e-0caf44a80a0f', '5-Visit Pass', 'per_visit', 35000, 5),
  ('c1000000-0000-4000-8000-000000000004', 'ae608191-14f5-48c6-ba3e-0caf44a80a0f', '10-Visit Pass', 'per_visit', 80000, 10)
on conflict (id) do nothing;
commit;
