-- Repair the three customer flows without replacing the existing schedule,
-- order, or ledger model.

-- A customer can keep a cancelled historic routine, but cannot accidentally
-- create two live commitments for the same pack, address, and delivery slot.
create unique index if not exists routines_live_commitment_unique
on public.routines(customer_id, variant_id, address_id, time_slot_start)
where status in ('active', 'paused')
  and variant_id is not null
  and address_id is not null;

-- The client may save only a schedule that belongs to its authenticated user,
-- uses an available recurring product, and points at one of the configured
-- delivery slots. This keeps the recurring commitment server-validated.
create or replace function public.save_customer_routine(
  p_routine_id uuid,
  p_product_id uuid,
  p_variant_id uuid,
  p_address_id uuid,
  p_quantity numeric,
  p_active_days smallint[],
  p_delivery_window text,
  p_start_date date,
  p_end_date date default null
)
returns public.routines
language plpgsql
security invoker
set search_path = ''
as $function$
declare
  v_customer_id uuid := (select auth.uid());
  v_slot public.delivery_slots;
  v_result public.routines;
  v_next_date date;
begin
  if v_customer_id is null then
    raise exception 'authentication required' using errcode = '42501';
  end if;
  if p_quantity is null or p_quantity <= 0 then
    raise exception 'quantity must be greater than zero' using errcode = '22023';
  end if;
  if p_start_date is null or (p_end_date is not null and p_end_date < p_start_date) then
    raise exception 'invalid schedule dates' using errcode = '22023';
  end if;
  if p_active_days is null or cardinality(p_active_days) = 0
     or exists (select 1 from unnest(p_active_days) as day where day not between 1 and 7) then
    raise exception 'choose at least one delivery day' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.addresses as address
    where address.id = p_address_id and address.customer_id = v_customer_id
  ) then
    raise exception 'address not found' using errcode = '22023';
  end if;
  if not exists (
    select 1
    from public.product_variants as variant
    join public.products as product on product.id = variant.product_id
    join public.inventory as inventory on inventory.variant_id = variant.id
    where variant.id = p_variant_id
      and variant.product_id = p_product_id
      and variant.active and product.active and product.supports_schedule
      and inventory.quantity > 0
      and inventory.availability not in ('unavailable', 'temporarily_unavailable')
  ) then
    raise exception 'recurring product is unavailable' using errcode = '22023';
  end if;
  select slot.* into v_slot
  from public.delivery_slots as slot
  where slot.active and slot.slot_type = p_delivery_window
  order by slot.sort_position, slot.start_time
  limit 1;
  if v_slot.id is null then
    raise exception 'delivery slot unavailable' using errcode = '22023';
  end if;

  select candidate::date into v_next_date
  from generate_series(
    greatest(p_start_date, timezone('Asia/Kolkata', now())::date + 1),
    greatest(p_start_date, timezone('Asia/Kolkata', now())::date + 1) + 14,
    interval '1 day'
  ) as candidate
  where extract(isodow from candidate)::smallint = any(p_active_days)
    and (p_end_date is null or candidate::date <= p_end_date)
  order by candidate
  limit 1;

  if p_routine_id is null then
    insert into public.routines(
      customer_id, product_id, variant_id, address_id, quantity,
      morning_quantity, evening_quantity, active_days, frequency, status,
      payment_plan, time_slot_start, time_slot_end, start_date, end_date,
      next_delivery_date
    ) values (
      v_customer_id, p_product_id, p_variant_id, p_address_id, p_quantity,
      case when p_delivery_window = 'morning' then p_quantity else 0 end,
      case when p_delivery_window = 'evening' then p_quantity else 0 end,
      array(select distinct day from unnest(p_active_days) as day order by day),
      case when cardinality(p_active_days) = 7 then 'daily' else 'selected_days' end,
      'active', 'per_delivery', v_slot.start_time, v_slot.end_time,
      p_start_date, p_end_date, v_next_date
    ) returning * into v_result;
  else
    update public.routines as routine
    set product_id = p_product_id,
        variant_id = p_variant_id,
        address_id = p_address_id,
        quantity = p_quantity,
        morning_quantity = case when p_delivery_window = 'morning' then p_quantity else 0 end,
        evening_quantity = case when p_delivery_window = 'evening' then p_quantity else 0 end,
        active_days = array(select distinct day from unnest(p_active_days) as day order by day),
        frequency = case when cardinality(p_active_days) = 7 then 'daily' else 'selected_days' end,
        time_slot_start = v_slot.start_time,
        time_slot_end = v_slot.end_time,
        start_date = p_start_date,
        end_date = p_end_date,
        next_delivery_date = v_next_date,
        updated_at = now()
    where routine.id = p_routine_id and routine.customer_id = v_customer_id
    returning * into v_result;
    if v_result.id is null then
      raise exception 'schedule not found' using errcode = 'P0002';
    end if;
  end if;
  return v_result;
end;
$function$;

revoke all on function public.save_customer_routine(uuid, uuid, uuid, uuid, numeric, smallint[], text, date, date)
from public, anon;
grant execute on function public.save_customer_routine(uuid, uuid, uuid, uuid, numeric, smallint[], text, date, date)
to authenticated;

-- The monthly account is a credit facility: charge the order at creation, not
-- only after delivery. A subsequent cancelled/failed order is reversed once.
alter table public.monthly_account_entries
  drop constraint if exists monthly_account_entries_entry_type_check;
alter table public.monthly_account_entries
  add constraint monthly_account_entries_entry_type_check
  check (entry_type in ('purchase', 'payment', 'adjustment', 'previous_balance', 'reversal'));

create or replace function private.record_monthly_order_purchase()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_account public.monthly_accounts;
  v_balance numeric;
  v_amount numeric := coalesce(new.total, new.subtotal + new.delivery_fee);
  v_inserted integer := 0;
  v_is_reversal boolean := false;
begin
  if new.payment_plan <> 'monthly' then
    return new;
  end if;

  if tg_op = 'INSERT' then
    if new.status in ('cancelled', 'failed', 'failed_delivery') then
      return new;
    end if;
  elsif new.status in ('cancelled', 'failed', 'failed_delivery')
        and old.status not in ('cancelled', 'failed', 'failed_delivery') then
    if not exists (
      select 1 from public.monthly_account_entries as entry
      where entry.order_id = new.id and entry.entry_type = 'purchase'
    ) then
      return new;
    end if;
    if exists (
      select 1 from public.monthly_account_entries as entry
      where entry.order_id = new.id and entry.entry_type = 'reversal'
    ) then
      return new;
    end if;
    v_is_reversal := true;
  else
    return new;
  end if;

  insert into public.monthly_accounts(customer_id, month, total, paid, status)
  values(new.customer_id, date_trunc('month', new.scheduled_date)::date, 0, 0, 'open')
  on conflict(customer_id, month) do nothing;

  select account.* into v_account
  from public.monthly_accounts as account
  where account.customer_id = new.customer_id
    and account.month = date_trunc('month', new.scheduled_date)::date
  for update;

  if v_is_reversal then
    v_balance := (v_account.total - v_account.paid) - v_amount;
    insert into public.monthly_account_entries(
      account_id, customer_id, entry_type, amount, resulting_balance, order_id, note
    ) values (
      v_account.id, new.customer_id, 'reversal', -v_amount, v_balance,
      new.id, 'Cancelled monthly order reversed'
    );
  else
    v_balance := (v_account.total - v_account.paid) + v_amount;
    insert into public.monthly_account_entries(
      account_id, customer_id, entry_type, amount, resulting_balance, order_id, note
    ) values (
      v_account.id, new.customer_id, 'purchase', v_amount, v_balance,
      new.id, 'Monthly order placed'
    ) on conflict do nothing;
  end if;
  get diagnostics v_inserted = row_count;

  if v_inserted = 1 then
    update public.monthly_accounts as account
    set total = account.total + case when v_is_reversal then -v_amount else v_amount end,
        status = case
          when account.total + case when v_is_reversal then -v_amount else v_amount end - account.paid <= 0 then 'paid'
          else 'due'
        end
    where account.id = v_account.id;
  end if;
  return new;
end;
$function$;

revoke all on function private.record_monthly_order_purchase() from public, anon, authenticated;
drop trigger if exists orders_record_monthly_purchase on public.orders;
create trigger orders_record_monthly_purchase
after insert or update of status on public.orders
for each row execute function private.record_monthly_order_purchase();
