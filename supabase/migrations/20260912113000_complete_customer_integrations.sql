-- Complete customer integrations without altering existing order/auth flows.

-- ---------------------------------------------------------------------------
-- Recurring orders: remove the delivery_window name collision and calculate
-- the next eligible date from each routine's selected weekdays.
-- ---------------------------------------------------------------------------
create or replace function private.generate_routine_orders(p_delivery_date date)
returns integer
language plpgsql
security definer
set search_path = ''
as $function$
declare
  routine_row record;
  override_row public.routine_overrides;
  inventory_row public.inventory;
  variant_row public.product_variants;
  area_row public.service_areas;
  slot_row public.delivery_slots;
  created_order public.orders;
  v_delivery_window text;
  v_delivery_quantity numeric;
  v_next_date date;
  created_count integer := 0;
begin
  for routine_row in
    select r.*
    from public.routines as r
    where r.status = 'active'
      and r.start_date <= p_delivery_date
      and coalesce(r.next_delivery_date, r.start_date) <= p_delivery_date
      and (r.end_date is null or r.end_date >= p_delivery_date)
      and extract(isodow from p_delivery_date)::smallint = any(r.active_days)
    order by r.created_at
    for update
  loop
    v_delivery_window := case
      when routine_row.time_slot_start < time '12:00' then 'morning'
      else 'evening'
    end;

    if exists (
      select 1
      from public.schedule_occurrences as occurrence
      where occurrence.routine_id = routine_row.id
        and occurrence.delivery_date = p_delivery_date
        and occurrence.delivery_window = v_delivery_window
    ) then
      continue;
    end if;

    select override.*
    into override_row
    from public.routine_overrides as override
    where override.routine_id = routine_row.id
      and override.date = p_delivery_date;

    v_delivery_quantity := coalesce(override_row.new_quantity, routine_row.quantity);

    if coalesce(override_row.skip, false) then
      insert into public.schedule_occurrences(
        routine_id, delivery_date, delivery_window, quantity, status
      ) values (
        routine_row.id, p_delivery_date, v_delivery_window,
        greatest(v_delivery_quantity, 0.001), 'skipped'
      );

      select candidate::date
      into v_next_date
      from generate_series(
        p_delivery_date + 1,
        p_delivery_date + 14,
        interval '1 day'
      ) as candidate
      where extract(isodow from candidate)::smallint = any(routine_row.active_days)
        and (routine_row.end_date is null or candidate::date <= routine_row.end_date)
      order by candidate
      limit 1;

      update public.routines as r
      set next_delivery_date = v_next_date,
          updated_at = now()
      where r.id = routine_row.id;
      continue;
    end if;

    select area.*
    into area_row
    from public.service_areas as area
    where area.active
      and area.postal_code = (
        select address.postal_code
        from public.addresses as address
        where address.id = routine_row.address_id
          and address.customer_id = routine_row.customer_id
      )
    limit 1;

    select slot.*
    into slot_row
    from public.delivery_slots as slot
    where slot.active
      and slot.slot_type = v_delivery_window
    order by slot.sort_position, slot.start_time
    limit 1
    for update;

    if area_row.id is null
       or slot_row.id is null
       or exists (
         select 1 from public.closure_dates as closure
         where closure.date = p_delivery_date
       )
       or (
         slot_row.maximum_orders is not null
         and (
           select count(*)
           from public.orders as existing_order
           where existing_order.scheduled_date = p_delivery_date
             and existing_order.delivery_window = v_delivery_window
             and existing_order.status not in ('cancelled', 'failed', 'failed_delivery')
         ) >= slot_row.maximum_orders
       ) then
      continue;
    end if;

    select variant.*
    into variant_row
    from public.product_variants as variant
    where variant.id = routine_row.variant_id
      and variant.active;

    select inventory.*
    into inventory_row
    from public.inventory as inventory
    where inventory.variant_id = routine_row.variant_id
    for update;

    if variant_row.id is null
       or inventory_row.variant_id is null
       or inventory_row.quantity < v_delivery_quantity
       or inventory_row.availability in ('unavailable', 'temporarily_unavailable') then
      continue;
    end if;

    insert into public.orders(
      customer_id, routine_id, address_id, order_type, scheduled_date,
      delivery_window, status, payment_method, payment_plan, payment_status,
      subtotal, delivery_fee, total
    ) values (
      routine_row.customer_id, routine_row.id, routine_row.address_id,
      'routine', p_delivery_date, v_delivery_window, 'received',
      'cash_on_delivery', routine_row.payment_plan, 'pending',
      variant_row.selling_price * v_delivery_quantity,
      area_row.delivery_charge,
      variant_row.selling_price * v_delivery_quantity + area_row.delivery_charge
    ) returning * into created_order;

    insert into public.order_items(
      order_id, product_id, variant_id, quantity, unit_price, unit
    ) values (
      created_order.id, routine_row.product_id, variant_row.id,
      v_delivery_quantity, variant_row.selling_price, variant_row.unit
    );

    update public.inventory as inventory
    set quantity = inventory.quantity - v_delivery_quantity,
        availability = case
          when inventory.quantity - v_delivery_quantity = 0 then 'unavailable'
          when inventory.quantity - v_delivery_quantity <= inventory.low_stock_threshold then 'low_stock'
          else 'available'
        end,
        updated_at = now()
    where inventory.variant_id = variant_row.id;

    insert into public.schedule_occurrences(
      routine_id, delivery_date, delivery_window, quantity, status, order_id
    ) values (
      routine_row.id, p_delivery_date, v_delivery_window,
      v_delivery_quantity, 'generated', created_order.id
    );

    insert into public.order_status_history(order_id, new_status, note)
    values(created_order.id, 'received', 'Recurring order generated');

    insert into public.notifications(
      type, title, body, channel, status, related_entity_type, related_entity_id
    ) values (
      'new_order', 'Recurring order received',
      'A recurring delivery is ready for review.', 'in_app', 'pending',
      'order', created_order.id::text
    );

    select candidate::date
    into v_next_date
    from generate_series(
      p_delivery_date + 1,
      p_delivery_date + 14,
      interval '1 day'
    ) as candidate
    where extract(isodow from candidate)::smallint = any(routine_row.active_days)
      and (routine_row.end_date is null or candidate::date <= routine_row.end_date)
    order by candidate
    limit 1;

    update public.routines as r
    set next_delivery_date = v_next_date,
        updated_at = now()
    where r.id = routine_row.id;

    created_count := created_count + 1;
  end loop;

  return created_count;
end;
$function$;

revoke all on function private.generate_routine_orders(date) from public, anon, authenticated;

-- Move stale schedules to their next valid future weekday. This deliberately
-- does not backfill missed historic deliveries.
with next_dates as (
  select r.id,
    (
      select candidate::date
      from generate_series(
        greatest(r.start_date, timezone('Asia/Kolkata', now())::date + 1),
        greatest(r.start_date, timezone('Asia/Kolkata', now())::date + 1) + 14,
        interval '1 day'
      ) as candidate
      where extract(isodow from candidate)::smallint = any(r.active_days)
        and (r.end_date is null or candidate::date <= r.end_date)
      order by candidate
      limit 1
    ) as next_date
  from public.routines as r
  where r.status = 'active'
    and coalesce(r.next_delivery_date, r.start_date) < timezone('Asia/Kolkata', now())::date + 1
)
update public.routines as routine
set next_delivery_date = next_dates.next_date,
    updated_at = now()
from next_dates
where routine.id = next_dates.id;

-- ---------------------------------------------------------------------------
-- Customer notifications: distinguish customer/global/admin messages and use
-- per-customer read receipts so global announcements remain globally visible.
-- ---------------------------------------------------------------------------
alter table public.notifications
  add column if not exists audience text not null default 'admin',
  add column if not exists title_hi text,
  add column if not exists body_hi text;

alter table public.notifications
  drop constraint if exists notifications_audience_check;
alter table public.notifications
  add constraint notifications_audience_check
  check (audience in ('admin', 'customer', 'global'));

update public.notifications
set audience = case when customer_id is null then 'admin' else 'customer' end;

create table if not exists public.notification_reads (
  notification_id uuid not null references public.notifications(id) on delete cascade,
  customer_id uuid not null references public.customers(id) on delete cascade,
  read_at timestamptz not null default now(),
  primary key(notification_id, customer_id)
);

alter table public.notification_reads enable row level security;
drop policy if exists notification_reads_owner_select on public.notification_reads;
create policy notification_reads_owner_select
on public.notification_reads for select to authenticated
using (customer_id = (select auth.uid()));
drop policy if exists notification_reads_owner_insert on public.notification_reads;
create policy notification_reads_owner_insert
on public.notification_reads for insert to authenticated
with check (customer_id = (select auth.uid()));
drop policy if exists notification_reads_owner_delete on public.notification_reads;
create policy notification_reads_owner_delete
on public.notification_reads for delete to authenticated
using (customer_id = (select auth.uid()));

drop policy if exists notifications_owner_or_admin_read on public.notifications;
create policy notifications_customer_or_admin_read
on public.notifications for select to authenticated
using (
  customer_id = (select auth.uid())
  or audience = 'global'
  or (select private.has_admin_role(null))
);

grant select on public.notifications to authenticated;
grant select, insert, delete on public.notification_reads to authenticated;

-- Important customer milestones, inserted in the same transaction as the
-- status change. Repeating the same status cannot create a second event.
create unique index if not exists notifications_customer_order_milestone_unique
on public.notifications(customer_id, type, related_entity_id)
where audience = 'customer' and related_entity_type = 'order';

create or replace function private.notify_customer_order_status()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_title text;
  v_title_hi text;
  v_body text;
  v_body_hi text;
begin
  if new.status = old.status
     or new.status not in ('confirmed', 'out_for_delivery', 'delivered') then
    return new;
  end if;

  case new.status
    when 'confirmed' then
      v_title := 'Order confirmed';
      v_title_hi := 'ऑर्डर कन्फर्म हुआ';
      v_body := 'Your Apani Dairy order has been confirmed.';
      v_body_hi := 'आपका Apani Dairy ऑर्डर कन्फर्म हो गया है।';
    when 'out_for_delivery' then
      v_title := 'Out for delivery';
      v_title_hi := 'डिलीवरी के लिए निकला';
      v_body := 'Your order is out for delivery.';
      v_body_hi := 'आपका ऑर्डर डिलीवरी के लिए निकल चुका है।';
    when 'delivered' then
      v_title := 'Order delivered';
      v_title_hi := 'ऑर्डर पहुँच गया';
      v_body := 'Please inspect your order and contact support if anything is incorrect.';
      v_body_hi := 'कृपया अपना ऑर्डर जाँचें और किसी समस्या पर सहायता से संपर्क करें।';
  end case;

  insert into public.notifications(
    customer_id, type, title, title_hi, body, body_hi, channel, status,
    audience, related_entity_type, related_entity_id
  ) values (
    new.customer_id, 'order_' || new.status, v_title, v_title_hi,
    v_body, v_body_hi, 'in_app', 'sent', 'customer', 'order', new.id::text
  ) on conflict do nothing;

  return new;
end;
$function$;

drop trigger if exists orders_customer_status_notification on public.orders;
create trigger orders_customer_status_notification
after update of status on public.orders
for each row execute function private.notify_customer_order_status();

-- ---------------------------------------------------------------------------
-- Transactional email outbox. No frontend role can read or mutate it. Email
-- delivery is asynchronous so a provider failure never rolls back the order.
-- ---------------------------------------------------------------------------
create table if not exists private.order_email_events (
  id uuid primary key default gen_random_uuid(),
  event_key text not null unique,
  order_id uuid not null references public.orders(id) on delete cascade,
  event_type text not null check (event_type in (
    'order_received', 'order_confirmed', 'order_out_for_delivery', 'order_delivered'
  )),
  status text not null default 'pending' check (status in ('pending', 'processing', 'sent', 'failed')),
  attempts integer not null default 0 check (attempts >= 0),
  last_error text,
  next_attempt_at timestamptz not null default now(),
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

revoke all on private.order_email_events from public, anon, authenticated;

create index if not exists order_email_events_pending_idx
on private.order_email_events(status, next_attempt_at, created_at)
where status in ('pending', 'failed');

create or replace function public.claim_order_email_events(p_limit integer default 10)
returns table(id uuid, event_key text, order_id uuid, event_type text, attempts integer)
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if coalesce(current_setting('request.jwt.claim.role', true), '') <> 'service_role' then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  return query
  with claimed as (
    select event.id
    from private.order_email_events as event
    where event.status in ('pending', 'failed')
      and event.next_attempt_at <= now()
      and event.attempts < 5
    order by event.created_at
    for update skip locked
    limit least(greatest(p_limit, 1), 25)
  )
  update private.order_email_events as event
  set status = 'processing',
      attempts = event.attempts + 1,
      updated_at = now()
  from claimed
  where event.id = claimed.id
  returning event.id, event.event_key, event.order_id, event.event_type, event.attempts;
end;
$function$;

create or replace function public.complete_order_email_event(
  p_event_id uuid,
  p_sent boolean,
  p_error text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if coalesce(current_setting('request.jwt.claim.role', true), '') <> 'service_role' then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  update private.order_email_events as event
  set status = case when p_sent then 'sent' else 'failed' end,
      sent_at = case when p_sent then now() else event.sent_at end,
      last_error = case when p_sent then null else left(coalesce(p_error, 'Unknown email error'), 1000) end,
      next_attempt_at = case
        when p_sent then event.next_attempt_at
        else now() + make_interval(mins => least(60, power(2, event.attempts)::integer))
      end,
      updated_at = now()
  where event.id = p_event_id;
end;
$function$;

revoke all on function public.claim_order_email_events(integer) from public, anon, authenticated;
revoke all on function public.complete_order_email_event(uuid, boolean, text) from public, anon, authenticated;
grant execute on function public.claim_order_email_events(integer) to service_role;
grant execute on function public.complete_order_email_event(uuid, boolean, text) to service_role;

create or replace function private.enqueue_order_email_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_event_type text;
begin
  if tg_op = 'INSERT' then
    v_event_type := 'order_received';
  elsif new.status = old.status then
    return new;
  elsif new.status = 'confirmed' then
    v_event_type := 'order_confirmed';
  elsif new.status = 'out_for_delivery' then
    v_event_type := 'order_out_for_delivery';
  elsif new.status = 'delivered' then
    v_event_type := 'order_delivered';
  else
    return new;
  end if;

  insert into private.order_email_events(event_key, order_id, event_type)
  values(v_event_type || ':' || new.id::text, new.id, v_event_type)
  on conflict (event_key) do nothing;
  return new;
end;
$function$;

drop trigger if exists orders_email_event_insert on public.orders;
create trigger orders_email_event_insert
after insert on public.orders
for each row execute function private.enqueue_order_email_event();

drop trigger if exists orders_email_event_status on public.orders;
create trigger orders_email_event_status
after update of status on public.orders
for each row execute function private.enqueue_order_email_event();

-- ---------------------------------------------------------------------------
-- Monthly account entries. Customers can read only; trusted triggers/admins
-- create balance changes. A delivered monthly order becomes a purchase entry.
-- ---------------------------------------------------------------------------
create table if not exists public.monthly_account_entries (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.monthly_accounts(id) on delete cascade,
  customer_id uuid not null references public.customers(id) on delete cascade,
  entry_type text not null check (entry_type in ('purchase', 'payment', 'adjustment', 'previous_balance')),
  amount numeric not null check (amount <> 0),
  resulting_balance numeric not null,
  order_id uuid references public.orders(id) on delete restrict,
  payment_id uuid references public.payments(id) on delete restrict,
  note text,
  created_at timestamptz not null default now()
);

create unique index if not exists monthly_entry_order_unique
on public.monthly_account_entries(order_id)
where order_id is not null and entry_type = 'purchase';
create unique index if not exists monthly_entry_payment_unique
on public.monthly_account_entries(payment_id)
where payment_id is not null and entry_type = 'payment';

alter table public.monthly_account_entries enable row level security;
create policy monthly_entries_owner_or_admin_read
on public.monthly_account_entries for select to authenticated
using (
  customer_id = (select auth.uid())
  or (select private.has_admin_role(array['super_admin','operations','customer_support']))
);
create policy monthly_entries_admin_insert
on public.monthly_account_entries for insert to authenticated
with check ((select private.has_admin_role(array['super_admin','operations','customer_support'])));

grant select on public.monthly_account_entries to authenticated;
grant insert on public.monthly_account_entries to authenticated;

create or replace function private.record_monthly_order_purchase()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_account public.monthly_accounts;
  v_balance numeric;
  v_inserted integer;
begin
  if new.status <> 'delivered'
     or old.status = 'delivered'
     or new.payment_plan <> 'monthly' then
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

  v_balance := (v_account.total - v_account.paid) + coalesce(new.total, new.subtotal + new.delivery_fee);

  insert into public.monthly_account_entries(
    account_id, customer_id, entry_type, amount, resulting_balance, order_id, note
  ) values (
    v_account.id, new.customer_id, 'purchase',
    coalesce(new.total, new.subtotal + new.delivery_fee), v_balance,
    new.id, 'Delivered monthly order'
  ) on conflict do nothing;

  get diagnostics v_inserted = row_count;

  update public.monthly_accounts as account
  set total = account.total + coalesce(new.total, new.subtotal + new.delivery_fee),
      status = 'due'
  where account.id = v_account.id
    and v_inserted = 1;

  return new;
end;
$function$;

revoke all on function private.notify_customer_order_status() from public, anon, authenticated;
revoke all on function private.enqueue_order_email_event() from public, anon, authenticated;
revoke all on function private.record_monthly_order_purchase() from public, anon, authenticated;

drop trigger if exists orders_record_monthly_purchase on public.orders;
create trigger orders_record_monthly_purchase
after update of status on public.orders
for each row execute function private.record_monthly_order_purchase();

-- ---------------------------------------------------------------------------
-- Bulk enquiry idempotency and minimum customer permissions.
-- ---------------------------------------------------------------------------
alter table public.bulk_enquiries
  add column if not exists required_date date,
  add column if not exists contact_name text,
  add column if not exists contact_phone text,
  add column if not exists notes text,
  add column if not exists client_request_id uuid;

create unique index if not exists bulk_enquiries_customer_request_unique
on public.bulk_enquiries(customer_id, client_request_id)
where client_request_id is not null;

-- Existing owner policy remains authoritative; remove broad delete/update
-- privileges so customers can submit and inspect, but not rewrite enquiries.
drop policy if exists bulk_own_all on public.bulk_enquiries;
create policy bulk_enquiries_owner_read
on public.bulk_enquiries for select to authenticated
using (
  customer_id = (select auth.uid())
  or (select private.has_admin_role(array['super_admin','operations','customer_support']))
);
create policy bulk_enquiries_owner_insert
on public.bulk_enquiries for insert to authenticated
with check (customer_id = (select auth.uid()));
create policy bulk_enquiries_admin_update
on public.bulk_enquiries for update to authenticated
using ((select private.has_admin_role(array['super_admin','operations','customer_support'])))
with check ((select private.has_admin_role(array['super_admin','operations','customer_support'])));

revoke all on public.bulk_enquiries from anon;
revoke update, delete, truncate on public.bulk_enquiries from authenticated;
grant select, insert on public.bulk_enquiries to authenticated;

-- Realtime is useful for order history and customer notifications. Do not
-- touch objects inside the locked realtime schema.
do $do$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'order_status_history'
  ) then
    alter publication supabase_realtime add table public.order_status_history;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'notifications'
  ) then
    alter publication supabase_realtime add table public.notifications;
  end if;
end
$do$;
