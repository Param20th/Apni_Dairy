
alter table public.addresses
  add column if not exists label text,
  add column if not exists house_number text;

alter table public.routines
  add column if not exists variant_id uuid references public.product_variants(id) on delete restrict,
  add column if not exists frequency text not null default 'daily',
  add column if not exists unit text,
  add column if not exists time_slot_start time not null default '06:00',
  add column if not exists time_slot_end time not null default '08:00',
  add column if not exists end_date date,
  add column if not exists next_delivery_date date,
  add column if not exists address_id uuid references public.addresses(id) on delete restrict,
  add column if not exists notes text;

alter table public.routines
  alter column payment_plan set default 'per_delivery';

alter table public.routines
  drop constraint if exists routines_frequency_check,
  add constraint routines_frequency_check
    check (frequency in ('daily', 'selected_days', 'one_time')),
  drop constraint if exists routines_time_slot_check,
  add constraint routines_time_slot_check check (time_slot_start < time_slot_end),
  drop constraint if exists routines_date_range_check,
  add constraint routines_date_range_check check (end_date is null or end_date >= start_date),
  drop constraint if exists routines_selected_days_check,
  add constraint routines_selected_days_check check (
    (frequency = 'daily' and active_days = array[1,2,3,4,5,6,7]::smallint[])
    or (frequency = 'selected_days' and cardinality(active_days) > 0)
    or frequency = 'one_time'
  );

alter table public.routine_overrides
  add column if not exists exception_type text not null default 'skip';

alter table public.routine_overrides
  drop constraint if exists routine_overrides_exception_type_check,
  add constraint routine_overrides_exception_type_check
    check (exception_type in ('skip', 'quantity_override', 'cancelled')),
  drop constraint if exists routine_overrides_payload_check,
  add constraint routine_overrides_payload_check check (
    (exception_type in ('skip', 'cancelled') and skip)
    or (exception_type = 'quantity_override' and not skip and new_quantity is not null)
  );

alter table public.orders
  add column if not exists routine_id uuid references public.routines(id) on delete restrict,
  add column if not exists address_id uuid references public.addresses(id) on delete restrict;

alter table public.order_items
  add column if not exists variant_id uuid references public.product_variants(id) on delete restrict,
  add column if not exists unit text;

create unique index if not exists orders_one_routine_occurrence_idx
  on public.orders(routine_id, scheduled_date)
  where routine_id is not null;

create index if not exists routines_status_next_delivery_idx
  on public.routines(status, next_delivery_date)
  where status = 'active';
create index if not exists routines_variant_idx on public.routines(variant_id)
  where variant_id is not null;
create index if not exists routines_address_idx on public.routines(address_id)
  where address_id is not null;
create index if not exists orders_status_scheduled_idx
  on public.orders(status, scheduled_date);
create index if not exists orders_routine_idx on public.orders(routine_id)
  where routine_id is not null;

create table if not exists public.customer_notes (
  id bigint generated always as identity primary key,
  customer_id uuid not null references public.customers(id) on delete cascade,
  note text not null check (length(trim(note)) between 1 and 2000),
  created_by uuid not null references public.admin_users(user_id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.customer_notes enable row level security;
create index if not exists customer_notes_customer_created_idx
  on public.customer_notes(customer_id, created_at desc);

drop policy if exists customers_admin_read on public.customers;
create policy customers_admin_read on public.customers
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','customer_support'])));

drop policy if exists addresses_admin_read on public.addresses;
create policy addresses_admin_read on public.addresses
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','delivery_manager','customer_support'])));

drop policy if exists routines_admin_read on public.routines;
create policy routines_admin_read on public.routines
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','delivery_manager','customer_support'])));
drop policy if exists routines_admin_update on public.routines;
create policy routines_admin_update on public.routines
  for update to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])))
  with check ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])));

drop policy if exists overrides_admin_read on public.routine_overrides;
create policy overrides_admin_read on public.routine_overrides
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','delivery_manager','customer_support'])));

drop policy if exists orders_admin_read on public.orders;
create policy orders_admin_read on public.orders
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','delivery_manager','customer_support'])));
drop policy if exists orders_admin_insert on public.orders;
create policy orders_admin_insert on public.orders
  for insert to authenticated
  with check ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])));
drop policy if exists orders_admin_update on public.orders;
create policy orders_admin_update on public.orders
  for update to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])))
  with check ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])));

drop policy if exists order_items_admin_read on public.order_items;
create policy order_items_admin_read on public.order_items
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','delivery_manager','customer_support'])));
drop policy if exists order_items_admin_insert on public.order_items;
create policy order_items_admin_insert on public.order_items
  for insert to authenticated
  with check ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])));

drop policy if exists deliveries_admin_read on public.deliveries;
create policy deliveries_admin_read on public.deliveries
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','delivery_manager','customer_support'])));
drop policy if exists deliveries_admin_insert on public.deliveries;
create policy deliveries_admin_insert on public.deliveries
  for insert to authenticated
  with check ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])));
drop policy if exists deliveries_admin_update on public.deliveries;
create policy deliveries_admin_update on public.deliveries
  for update to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])))
  with check ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])));

drop policy if exists monthly_accounts_admin_read on public.monthly_accounts;
create policy monthly_accounts_admin_read on public.monthly_accounts
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','customer_support'])));
drop policy if exists payments_admin_read on public.payments;
create policy payments_admin_read on public.payments
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','customer_support'])));

drop policy if exists customer_notes_admin_read on public.customer_notes;
create policy customer_notes_admin_read on public.customer_notes
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','customer_support'])));
drop policy if exists customer_notes_admin_insert on public.customer_notes;
create policy customer_notes_admin_insert on public.customer_notes
  for insert to authenticated
  with check (
    created_by = (select auth.uid())
    and (select private.has_admin_role(array['super_admin','operations','customer_support']))
  );
drop policy if exists customer_notes_admin_update on public.customer_notes;
create policy customer_notes_admin_update on public.customer_notes
  for update to authenticated
  using (
    created_by = (select auth.uid())
    or (select private.has_admin_role(array['super_admin']))
  )
  with check (
    created_by = (select auth.uid())
    or (select private.has_admin_role(array['super_admin']))
  );
drop policy if exists customer_notes_admin_delete on public.customer_notes;
create policy customer_notes_admin_delete on public.customer_notes
  for delete to authenticated
  using (
    created_by = (select auth.uid())
    or (select private.has_admin_role(array['super_admin']))
  );

grant select on public.customer_notes to authenticated;
grant insert, update, delete on public.customer_notes to authenticated;
grant usage, select on sequence public.customer_notes_id_seq to authenticated;
grant update on public.orders to authenticated;
grant insert, update on public.deliveries to authenticated;

create or replace function public.admin_overview_metrics()
returns jsonb
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  business_date date := timezone('Asia/Kolkata', now())::date;
begin
  if not private.has_admin_role(null) then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  return jsonb_build_object(
    'business_date', business_date,
    'today_orders', (select count(*) from public.orders where scheduled_date = business_date),
    'scheduled_deliveries', (select count(*) from public.routines where status = 'active' and next_delivery_date = business_date),
    'pending_orders', (select count(*) from public.orders where status in ('received','preparing')),
    'low_stock', (select count(*) from public.inventory where quantity > 0 and quantity <= low_stock_threshold),
    'out_of_stock', (select count(*) from public.inventory where quantity = 0 or availability = 'unavailable'),
    'today_revenue', (select coalesce(sum(total),0) from public.orders where scheduled_date = business_date and payment_status = 'paid')
  );
end;
$$;

revoke all on function public.admin_overview_metrics() from public, anon;
grant execute on function public.admin_overview_metrics() to authenticated;
