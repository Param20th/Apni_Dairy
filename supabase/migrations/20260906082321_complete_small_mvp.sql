-- Small real-world MVP completion: single-business setup, slot capacity,
-- lightweight customers, and recurring order generation. No seed/demo data.

create extension if not exists pg_cron;

alter table public.dairies
  add column if not exists name_hi text,
  add column if not exists whatsapp_number text,
  add column if not exists postal_code text,
  add column if not exists description text,
  add column if not exists active boolean not null default true,
  add column if not exists updated_at timestamptz not null default now();

drop policy if exists verified_dairies_read on public.dairies;
create policy dairies_public_active_read on public.dairies
  for select to anon, authenticated using (active and verified);
create policy dairies_admin_all on public.dairies
  for all to authenticated
  using ((select private.has_admin_role(array['super_admin','operations'])))
  with check ((select private.has_admin_role(array['super_admin','operations'])));
grant select on public.dairies to anon, authenticated;
grant insert, update on public.dairies to authenticated;

-- Align legacy constraints with the statuses and payment values already used by
-- the current order RPC and admin dashboard.
alter table public.orders drop constraint if exists orders_status_check;
alter table public.orders add constraint orders_status_check check (
  status in ('received','confirmed','preparing','out_for_delivery','delivered','failed','failed_delivery','cancelled')
);
alter table public.orders drop constraint if exists orders_payment_method_check;
alter table public.orders add constraint orders_payment_method_check check (
  payment_method in ('upi','cash','cash_on_delivery')
);
alter table public.orders drop constraint if exists orders_payment_plan_check;
alter table public.orders add constraint orders_payment_plan_check check (
  payment_plan in ('pay_now','per_delivery','monthly','prepaid')
);
alter table public.orders drop constraint if exists orders_payment_status_check;
alter table public.orders add constraint orders_payment_status_check check (
  payment_status in ('pending','paid','failed','refunded','partially_refunded')
);

create index if not exists orders_slot_capacity_idx
  on public.orders(scheduled_date, delivery_window, status);
create index if not exists routine_generation_idx
  on public.routines(status, start_date, next_delivery_date);

create or replace function public.available_delivery_slots(p_delivery_date date)
returns setof public.delivery_slots
language sql
stable
security invoker
set search_path=''
as $$
  select slot.*
  from public.delivery_slots slot
  where slot.active
    and not exists (
      select 1 from public.closure_dates closure
      where closure.date = p_delivery_date
    )
    and (
      slot.maximum_orders is null or
      (
        select count(*)
        from public.orders order_row
        where order_row.scheduled_date = p_delivery_date
          and order_row.delivery_window = slot.slot_type
          and order_row.status not in ('cancelled','failed','failed_delivery')
      ) < slot.maximum_orders
    )
  order by slot.sort_position, slot.start_time;
$$;
revoke all on function public.available_delivery_slots(date) from public;
grant execute on function public.available_delivery_slots(date) to anon, authenticated;

create or replace function public.admin_set_inventory(
  p_variant_id uuid,
  p_quantity numeric,
  p_low_stock_threshold numeric
)
returns public.inventory
language plpgsql
security invoker
set search_path=''
as $$
declare
  current_row public.inventory;
  delta numeric;
begin
  if not private.has_admin_role(array['super_admin','operations','inventory_manager']) then
    raise exception 'not authorized' using errcode='42501';
  end if;
  if p_quantity < 0 or p_low_stock_threshold < 0 then
    raise exception 'stock values must not be negative' using errcode='22023';
  end if;
  select * into current_row from public.inventory where variant_id=p_variant_id for update;
  if current_row.variant_id is null then raise exception 'inventory not found' using errcode='P0002'; end if;
  delta := p_quantity-current_row.quantity;
  update public.inventory
  set quantity=p_quantity,
      low_stock_threshold=p_low_stock_threshold,
      availability=case when p_quantity=0 then 'unavailable' when p_quantity<=p_low_stock_threshold then 'low_stock' else 'available' end,
      updated_at=now()
  where variant_id=p_variant_id returning * into current_row;
  if delta <> 0 then
    insert into public.stock_movements(variant_id,quantity_change,quantity_after,reason,note,admin_user_id)
    values(p_variant_id,delta,p_quantity,'manual_correction','MVP stock/threshold update',(select auth.uid()));
  end if;
  return current_row;
end;
$$;
revoke all on function public.admin_set_inventory(uuid,numeric,numeric) from public,anon;
grant execute on function public.admin_set_inventory(uuid,numeric,numeric) to authenticated;

-- Replace checkout with the same server-side validation plus a row lock and
-- capacity check for the selected slot.
create or replace function public.create_customer_order(
  p_items jsonb,
  p_address_id uuid,
  p_scheduled_date date,
  p_delivery_window text,
  p_payment_method text,
  p_payment_plan text,
  p_customer_note text default null,
  p_client_request_id uuid default null,
  p_coupon_code text default null
)
returns public.orders
language plpgsql
security definer
set search_path=''
as $$
declare
  customer_id uuid := (select auth.uid());
  existing_order public.orders;
  created_order public.orders;
  address_row public.addresses;
  area_row public.service_areas;
  slot_row public.delivery_slots;
  line record;
  variant_row record;
  item_quantity numeric;
  subtotal_value numeric := 0;
  fee_value numeric := 0;
  discount_value numeric := 0;
  offer_row public.offers;
begin
  if customer_id is null then raise exception 'authentication required' using errcode='42501'; end if;
  if not exists(select 1 from public.customers where id=customer_id and status='active') then raise exception 'customer account unavailable' using errcode='42501'; end if;
  if p_delivery_window not in ('morning','evening') then raise exception 'invalid delivery window' using errcode='22023'; end if;
  if p_payment_method not in ('upi','cash_on_delivery','cash') then raise exception 'invalid payment method' using errcode='22023'; end if;
  if p_payment_plan not in ('pay_now','per_delivery','prepaid','monthly') then raise exception 'invalid payment plan' using errcode='22023'; end if;
  if p_scheduled_date < timezone('Asia/Kolkata',now())::date then raise exception 'delivery date is in the past' using errcode='22023'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items)=0 or jsonb_array_length(p_items)>50 then raise exception 'invalid cart' using errcode='22023'; end if;
  if p_client_request_id is not null then
    select * into existing_order from public.orders where customer_id=create_customer_order.customer_id and client_request_id=p_client_request_id;
    if existing_order.id is not null then return existing_order; end if;
  end if;
  select * into address_row from public.addresses where id=p_address_id and customer_id=create_customer_order.customer_id;
  if address_row.id is null then raise exception 'address not found' using errcode='22023'; end if;
  select * into area_row from public.service_areas where postal_code=address_row.postal_code and active limit 1;
  if area_row.id is null then raise exception 'delivery area unavailable' using errcode='22023'; end if;
  if exists(select 1 from public.closure_dates where date=p_scheduled_date) then raise exception 'delivery is closed on this date' using errcode='22023'; end if;
  select * into slot_row from public.delivery_slots where slot_type=p_delivery_window and active order by sort_position,start_time limit 1 for update;
  if slot_row.id is null then raise exception 'delivery slot unavailable' using errcode='22023'; end if;
  if slot_row.maximum_orders is not null and (
    select count(*) from public.orders
    where scheduled_date=p_scheduled_date and delivery_window=p_delivery_window
      and status not in ('cancelled','failed','failed_delivery')
  ) >= slot_row.maximum_orders then raise exception 'delivery slot is full' using errcode='22003'; end if;
  fee_value := area_row.delivery_charge;

  for line in select value from jsonb_array_elements(p_items) loop
    item_quantity := nullif(line.value->>'quantity','')::numeric;
    if item_quantity is null or item_quantity <= 0 then raise exception 'invalid quantity' using errcode='22023'; end if;
    select v.id,v.product_id,v.unit,v.selling_price,v.active,p.active product_active,p.supports_one_time,p.min_order_quantity,p.max_order_quantity,p.max_daily_quantity,i.quantity stock,i.availability
      into variant_row from public.product_variants v join public.products p on p.id=v.product_id join public.inventory i on i.variant_id=v.id
      where v.id=(line.value->>'variant_id')::uuid for update of i;
    if variant_row.id is null or not variant_row.active or not variant_row.product_active or not variant_row.supports_one_time or variant_row.availability in ('unavailable','temporarily_unavailable') or variant_row.stock < item_quantity then raise exception 'product unavailable' using errcode='22003'; end if;
    if item_quantity < variant_row.min_order_quantity or (variant_row.max_order_quantity is not null and item_quantity > variant_row.max_order_quantity) then raise exception 'quantity outside product limits' using errcode='22023'; end if;
    if variant_row.max_daily_quantity is not null and item_quantity + coalesce((select sum(oi.quantity) from public.order_items oi join public.orders o on o.id=oi.order_id where oi.product_id=variant_row.product_id and o.scheduled_date=p_scheduled_date and o.status not in ('cancelled','failed_delivery')),0) > variant_row.max_daily_quantity then raise exception 'daily product limit reached' using errcode='22003'; end if;
    subtotal_value := subtotal_value + variant_row.selling_price*item_quantity;
  end loop;
  if subtotal_value < area_row.minimum_order then raise exception 'minimum order not reached' using errcode='22023'; end if;

  if nullif(trim(p_coupon_code),'') is not null then
    select * into offer_row from public.offers where upper(code)=upper(trim(p_coupon_code)) and active and starts_at<=now() and ends_at>now() and offer_type in ('percentage','fixed') for update;
    if offer_row.id is null or subtotal_value < offer_row.minimum_order_value then raise exception 'coupon is invalid or expired' using errcode='22023'; end if;
    if offer_row.usage_limit is not null and (select count(*) from public.coupon_redemptions where offer_id=offer_row.id)>=offer_row.usage_limit then raise exception 'coupon usage limit reached' using errcode='22023'; end if;
    if (select count(*) from public.coupon_redemptions where offer_id=offer_row.id and customer_id=create_customer_order.customer_id)>=offer_row.per_customer_limit then raise exception 'coupon customer limit reached' using errcode='22023'; end if;
    discount_value := case when offer_row.offer_type='percentage' then subtotal_value*offer_row.discount_value/100 else offer_row.discount_value end;
    discount_value := least(discount_value,coalesce(offer_row.maximum_discount,discount_value),subtotal_value);
  end if;

  insert into public.orders(customer_id,address_id,order_type,scheduled_date,delivery_window,status,payment_method,payment_plan,payment_status,subtotal,delivery_fee,total,customer_note,client_request_id,coupon_code)
  values(customer_id,p_address_id,'one_time',p_scheduled_date,p_delivery_window,'received',p_payment_method,p_payment_plan,'pending',subtotal_value,fee_value,subtotal_value+fee_value-discount_value,p_customer_note,p_client_request_id,case when offer_row.id is null then null else offer_row.code end)
  returning * into created_order;
  for line in select value from jsonb_array_elements(p_items) loop
    item_quantity := (line.value->>'quantity')::numeric;
    select v.id,v.product_id,v.unit,v.selling_price into variant_row from public.product_variants v where v.id=(line.value->>'variant_id')::uuid;
    insert into public.order_items(order_id,product_id,variant_id,quantity,unit_price,unit) values(created_order.id,variant_row.product_id,variant_row.id,item_quantity,variant_row.selling_price,variant_row.unit);
    update public.inventory set quantity=quantity-item_quantity,availability=case when quantity-item_quantity=0 then 'unavailable' when quantity-item_quantity<=low_stock_threshold then 'low_stock' else 'available' end,updated_at=now() where variant_id=variant_row.id;
  end loop;
  insert into public.order_status_history(order_id,new_status,note,changed_by) values(created_order.id,'received','Order placed',customer_id);
  if offer_row.id is not null then insert into public.coupon_redemptions(offer_id,customer_id,order_id,discount_amount) values(offer_row.id,customer_id,created_order.id,discount_value); end if;
  if p_payment_method='upi' then
    insert into public.payments(customer_id,order_id,provider,amount,status,payment_method,notes)
    values(customer_id,created_order.id,'manual_upi',created_order.total,'created','upi','Payment verification pending');
  end if;
  insert into public.notifications(type,title,body,channel,status,related_entity_type,related_entity_id) values('new_order','New order received','A customer order is ready for review.','in_app','pending','order',created_order.id::text);
  return created_order;
end;
$$;
revoke all on function public.create_customer_order(jsonb,uuid,date,text,text,text,text,uuid,text) from public,anon;
grant execute on function public.create_customer_order(jsonb,uuid,date,text,text,text,text,uuid,text) to authenticated;

create or replace function private.generate_routine_orders(p_delivery_date date)
returns integer
language plpgsql
security definer
set search_path=''
as $$
declare
  routine_row record;
  override_row public.routine_overrides;
  inventory_row public.inventory;
  variant_row public.product_variants;
  area_row public.service_areas;
  slot_row public.delivery_slots;
  created_order public.orders;
  delivery_window text;
  delivery_quantity numeric;
  created_count integer := 0;
begin
  for routine_row in
    select r.* from public.routines r
    where r.status='active' and r.start_date<=p_delivery_date
      and (r.end_date is null or r.end_date>=p_delivery_date)
      and extract(isodow from p_delivery_date)::smallint=any(r.active_days)
    order by r.created_at
  loop
    delivery_window := case when routine_row.time_slot_start < time '12:00' then 'morning' else 'evening' end;
    if exists(select 1 from public.schedule_occurrences where routine_id=routine_row.id and delivery_date=p_delivery_date and delivery_window=generate_routine_orders.delivery_window) then continue; end if;
    select * into override_row from public.routine_overrides where routine_id=routine_row.id and date=p_delivery_date;
    delivery_quantity := coalesce(override_row.new_quantity,routine_row.quantity);
    if coalesce(override_row.skip,false) then
      insert into public.schedule_occurrences(routine_id,delivery_date,delivery_window,quantity,status)
      values(routine_row.id,p_delivery_date,delivery_window,greatest(delivery_quantity,0.001),'skipped');
      continue;
    end if;
    select * into area_row from public.service_areas where active and postal_code=(select postal_code from public.addresses where id=routine_row.address_id and customer_id=routine_row.customer_id) limit 1;
    select * into slot_row from public.delivery_slots where active and slot_type=delivery_window order by sort_position,start_time limit 1 for update;
    if area_row.id is null or slot_row.id is null or exists(select 1 from public.closure_dates where date=p_delivery_date) or
       (slot_row.maximum_orders is not null and (select count(*) from public.orders where scheduled_date=p_delivery_date and delivery_window=generate_routine_orders.delivery_window and status not in ('cancelled','failed','failed_delivery'))>=slot_row.maximum_orders) then
      continue;
    end if;
    select * into variant_row from public.product_variants where id=routine_row.variant_id and active;
    select * into inventory_row from public.inventory where variant_id=routine_row.variant_id for update;
    if variant_row.id is null or inventory_row.variant_id is null or inventory_row.quantity<delivery_quantity or inventory_row.availability in ('unavailable','temporarily_unavailable') then continue; end if;
    insert into public.orders(customer_id,routine_id,address_id,order_type,scheduled_date,delivery_window,status,payment_method,payment_plan,payment_status,subtotal,delivery_fee,total)
    values(routine_row.customer_id,routine_row.id,routine_row.address_id,'routine',p_delivery_date,delivery_window,'received','cash_on_delivery',routine_row.payment_plan,'pending',variant_row.selling_price*delivery_quantity,area_row.delivery_charge,variant_row.selling_price*delivery_quantity+area_row.delivery_charge)
    returning * into created_order;
    insert into public.order_items(order_id,product_id,variant_id,quantity,unit_price,unit)
    values(created_order.id,routine_row.product_id,variant_row.id,delivery_quantity,variant_row.selling_price,variant_row.unit);
    update public.inventory set quantity=quantity-delivery_quantity,availability=case when quantity-delivery_quantity=0 then 'unavailable' when quantity-delivery_quantity<=low_stock_threshold then 'low_stock' else 'available' end,updated_at=now() where variant_id=variant_row.id;
    insert into public.schedule_occurrences(routine_id,delivery_date,delivery_window,quantity,status,order_id)
    values(routine_row.id,p_delivery_date,delivery_window,delivery_quantity,'generated',created_order.id);
    insert into public.order_status_history(order_id,new_status,note) values(created_order.id,'received','Recurring order generated');
    insert into public.notifications(type,title,body,channel,status,related_entity_type,related_entity_id) values('new_order','Recurring order received','A recurring delivery is ready for review.','in_app','pending','order',created_order.id::text);
    update public.routines set next_delivery_date=p_delivery_date+1,updated_at=now() where id=routine_row.id;
    created_count := created_count+1;
  end loop;
  return created_count;
end;
$$;
revoke all on function private.generate_routine_orders(date) from public,anon,authenticated;

create or replace function public.admin_generate_routine_orders(p_delivery_date date default (timezone('Asia/Kolkata',now())::date+1))
returns integer
language plpgsql
security invoker
set search_path=''
as $$
begin
  if not private.has_admin_role(array['super_admin','operations','delivery_manager']) then raise exception 'not authorized' using errcode='42501'; end if;
  return private.generate_routine_orders(p_delivery_date);
end;
$$;
revoke all on function public.admin_generate_routine_orders(date) from public,anon;
grant execute on function public.admin_generate_routine_orders(date) to authenticated;

do $$
begin
  perform cron.unschedule('generate-next-day-routine-orders')
  where exists(select 1 from cron.job where jobname='generate-next-day-routine-orders');
  perform cron.schedule(
    'generate-next-day-routine-orders',
    '35 18 * * *',
    $job$select private.generate_routine_orders((timezone('Asia/Kolkata',now())::date+1));$job$
  );
end;
$$;
