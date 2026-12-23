-- Single-gym sandbox. Closed accounts retain only monthly totals.
create schema gym_reports;
revoke all on schema gym_reports from public,anon;
grant usage on schema gym_reports to authenticated;

create function gym_reports.revenue(report_year integer)
returns table(month_number integer, provider text, receipts bigint, centavos bigint)
language plpgsql security definer set search_path='' as $$
declare
  club uuid := private.owner_gym();
  first_day date;
  next_year date;
begin
  if report_year is null or report_year not between 2000 and 2100 then
    raise invalid_parameter_value;
  end if;
  first_day := make_date(report_year,1,1);
  next_year := make_date(report_year+1,1,1);
  return query
    with amounts as (
      select extract(month from p.paid_at at time zone 'Asia/Manila')::integer as mon,
        p.provider as method,1::bigint as n,p.amount_centavos::bigint as amount
      from public.payments p join public.memberships m on p.membership_id=m.id
      where m.gym_id=club and p.status='paid'
        and p.paid_at >= (first_day::timestamp at time zone 'Asia/Manila')
        and p.paid_at < (next_year::timestamp at time zone 'Asia/Manila')
      union all
      select extract(month from t.period)::integer,split_part(t.category,'/',2),t.events,t.centavos
      from private.closed_account_totals t
      where club='ae608191-14f5-48c6-ba3e-0caf44a80a0f'
        and t.period>=first_day and t.period<next_year
        and t.category in ('payment/cash/paid','payment/paymongo/paid')
    )
    select mon,method,sum(n)::bigint,sum(amount)::bigint
      from amounts group by mon,method order by mon,method;
end;
$$;

create function public.sandbox_revenue(report_year integer)
returns table(month_number integer,provider text,receipts bigint,centavos bigint)
language sql security invoker set search_path=''
as $$ select * from gym_reports.revenue(report_year) $$;
revoke all on function public.sandbox_revenue(integer),gym_reports.revenue(integer) from public,anon,service_role;
grant execute on function public.sandbox_revenue(integer),gym_reports.revenue(integer) to authenticated;
