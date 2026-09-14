-- Complete trusted admin controls for monthly accounts and bulk enquiries.

drop policy if exists monthly_accounts_admin_insert on public.monthly_accounts;
create policy monthly_accounts_admin_insert
on public.monthly_accounts for insert to authenticated
with check ((select private.has_admin_role(array['super_admin','operations','customer_support'])));

drop policy if exists monthly_accounts_admin_update on public.monthly_accounts;
create policy monthly_accounts_admin_update
on public.monthly_accounts for update to authenticated
using ((select private.has_admin_role(array['super_admin','operations','customer_support'])))
with check ((select private.has_admin_role(array['super_admin','operations','customer_support'])));

grant insert, update on public.monthly_accounts to authenticated;
grant update on public.bulk_enquiries to authenticated;

create or replace function public.admin_update_bulk_enquiry(
  p_enquiry_id uuid,
  p_status text
)
returns public.bulk_enquiries
language plpgsql
set search_path = ''
as $function$
declare
  v_result public.bulk_enquiries;
begin
  if not private.has_admin_role(array['super_admin','operations','customer_support']) then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  if p_status not in ('new','contacted','confirmed','closed','cancelled') then
    raise exception 'invalid enquiry status' using errcode = '22023';
  end if;
  update public.bulk_enquiries as enquiry
  set status = p_status
  where enquiry.id = p_enquiry_id
  returning * into v_result;
  if v_result.id is null then
    raise exception 'enquiry not found' using errcode = 'P0002';
  end if;
  return v_result;
end;
$function$;

revoke all on function public.admin_update_bulk_enquiry(uuid, text) from public, anon;
grant execute on function public.admin_update_bulk_enquiry(uuid, text) to authenticated;

create or replace function public.admin_record_monthly_adjustment(
  p_customer_id uuid,
  p_month date,
  p_amount numeric,
  p_note text
)
returns public.monthly_account_entries
language plpgsql
set search_path = ''
as $function$
declare
  v_account public.monthly_accounts;
  v_entry public.monthly_account_entries;
  v_month date := date_trunc('month', p_month)::date;
  v_balance numeric;
begin
  if not private.has_admin_role(array['super_admin','operations','customer_support']) then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  if p_amount = 0 then
    raise exception 'adjustment cannot be zero' using errcode = '22023';
  end if;

  insert into public.monthly_accounts(customer_id, month, total, paid, status)
  values(p_customer_id, v_month, 0, 0, 'open')
  on conflict(customer_id, month) do nothing;

  select account.* into v_account
  from public.monthly_accounts as account
  where account.customer_id = p_customer_id and account.month = v_month
  for update;

  v_balance := v_account.total - v_account.paid + p_amount;
  insert into public.monthly_account_entries(
    account_id, customer_id, entry_type, amount, resulting_balance, note
  ) values (
    v_account.id, p_customer_id, 'adjustment', p_amount, v_balance,
    nullif(trim(p_note), '')
  ) returning * into v_entry;

  update public.monthly_accounts as account
  set total = account.total + p_amount,
      status = case when v_balance <= 0 then 'paid' else 'due' end
  where account.id = v_account.id;
  return v_entry;
end;
$function$;

revoke all on function public.admin_record_monthly_adjustment(uuid, date, numeric, text)
from public, anon;
grant execute on function public.admin_record_monthly_adjustment(uuid, date, numeric, text)
to authenticated;

create or replace function private.record_monthly_payment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_order public.orders;
  v_account public.monthly_accounts;
  v_inserted integer;
  v_balance numeric;
begin
  if new.status <> 'captured'
     or (tg_op = 'UPDATE' and old.status = 'captured')
     or new.order_id is null then
    return new;
  end if;
  select orders.* into v_order
  from public.orders as orders
  where orders.id = new.order_id;
  if v_order.id is null or v_order.payment_plan <> 'monthly' then return new; end if;

  insert into public.monthly_accounts(customer_id, month, total, paid, status)
  values(v_order.customer_id, date_trunc('month', v_order.scheduled_date)::date, 0, 0, 'open')
  on conflict(customer_id, month) do nothing;
  select account.* into v_account
  from public.monthly_accounts as account
  where account.customer_id = v_order.customer_id
    and account.month = date_trunc('month', v_order.scheduled_date)::date
  for update;

  v_balance := v_account.total - v_account.paid - new.amount;
  insert into public.monthly_account_entries(
    account_id, customer_id, entry_type, amount, resulting_balance, payment_id, note
  ) values (
    v_account.id, v_order.customer_id, 'payment', -new.amount,
    v_balance, new.id, 'Verified payment'
  ) on conflict do nothing;
  get diagnostics v_inserted = row_count;

  update public.monthly_accounts as account
  set paid = account.paid + new.amount,
      status = case when v_balance <= 0 then 'paid' else 'due' end
  where account.id = v_account.id and v_inserted = 1;
  return new;
end;
$function$;

revoke all on function private.record_monthly_payment() from public, anon, authenticated;
drop trigger if exists payments_record_monthly_payment on public.payments;
create trigger payments_record_monthly_payment
after insert or update of status on public.payments
for each row execute function private.record_monthly_payment();
