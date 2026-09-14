-- Remove the PL/pgSQL/table-column name collision that blocked every checkout
-- carrying a client request id (all Flutter checkout requests).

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
  v_customer_id uuid := (select auth.uid());
  existing_order public.orders;
  created_order public.orders;
  address_row public.addresses;
  area_row public.service_areas;
  line record;
  variant_row record;
  item_quantity numeric;
  subtotal_value numeric := 0;
  fee_value numeric := 0;
  discount_value numeric := 0;
  offer_row public.offers;
begin
  if v_customer_id is null then raise exception 'authentication required' using errcode='42501'; end if;
  if not exists(select 1 from public.customers c where c.id=v_customer_id and c.status='active') then raise exception 'customer account unavailable' using errcode='42501'; end if;
  if p_delivery_window not in ('morning','evening') then raise exception 'invalid delivery window' using errcode='22023'; end if;
  if p_payment_method not in ('upi','cash_on_delivery','cash') then raise exception 'invalid payment method' using errcode='22023'; end if;
  if p_payment_plan not in ('pay_now','per_delivery','prepaid','monthly') then raise exception 'invalid payment plan' using errcode='22023'; end if;
  if p_scheduled_date < timezone('Asia/Kolkata',now())::date then raise exception 'delivery date is in the past' using errcode='22023'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items)=0 or jsonb_array_length(p_items)>50 then raise exception 'invalid cart' using errcode='22023'; end if;
  if p_client_request_id is not null then
    select * into existing_order from public.orders o where o.customer_id=v_customer_id and o.client_request_id=p_client_request_id;
    if existing_order.id is not null then return existing_order; end if;
  end if;
  select * into address_row from public.addresses a where a.id=p_address_id and a.customer_id=v_customer_id;
  if address_row.id is null then raise exception 'address not found' using errcode='22023'; end if;
  select * into area_row from public.service_areas a where a.postal_code=address_row.postal_code and a.active limit 1;
  if area_row.id is null then raise exception 'delivery area unavailable' using errcode='22023'; end if;
  if exists(select 1 from public.closure_dates c where c.date=p_scheduled_date) then raise exception 'delivery is closed on this date' using errcode='22023'; end if;
  if not exists(select 1 from public.delivery_slots s where s.slot_type=p_delivery_window and s.active) then raise exception 'delivery slot unavailable' using errcode='22023'; end if;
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
    select * into offer_row from public.offers o where upper(o.code)=upper(trim(p_coupon_code)) and o.active and o.starts_at<=now() and o.ends_at>now() and o.offer_type in ('percentage','fixed') for update;
    if offer_row.id is null or subtotal_value < offer_row.minimum_order_value then raise exception 'coupon is invalid or expired' using errcode='22023'; end if;
    if offer_row.usage_limit is not null and (select count(*) from public.coupon_redemptions cr where cr.offer_id=offer_row.id)>=offer_row.usage_limit then raise exception 'coupon usage limit reached' using errcode='22023'; end if;
    if (select count(*) from public.coupon_redemptions cr where cr.offer_id=offer_row.id and cr.customer_id=v_customer_id)>=offer_row.per_customer_limit then raise exception 'coupon customer limit reached' using errcode='22023'; end if;
    discount_value := case when offer_row.offer_type='percentage' then subtotal_value*offer_row.discount_value/100 else offer_row.discount_value end;
    discount_value := least(discount_value,coalesce(offer_row.maximum_discount,discount_value),subtotal_value);
  end if;

  insert into public.orders(customer_id,address_id,order_type,scheduled_date,delivery_window,status,payment_method,payment_plan,payment_status,subtotal,delivery_fee,total,customer_note,client_request_id,coupon_code)
  values(v_customer_id,p_address_id,'one_time',p_scheduled_date,p_delivery_window,'received',p_payment_method,p_payment_plan,'pending',subtotal_value,fee_value,subtotal_value+fee_value-discount_value,p_customer_note,p_client_request_id,case when offer_row.id is null then null else offer_row.code end)
  returning * into created_order;

  for line in select value from jsonb_array_elements(p_items) loop
    item_quantity := (line.value->>'quantity')::numeric;
    select v.id,v.product_id,v.unit,v.selling_price into variant_row from public.product_variants v where v.id=(line.value->>'variant_id')::uuid;
    insert into public.order_items(order_id,product_id,variant_id,quantity,unit_price,unit) values(created_order.id,variant_row.product_id,variant_row.id,item_quantity,variant_row.selling_price,variant_row.unit);
    update public.inventory set quantity=quantity-item_quantity,availability=case when quantity-item_quantity=0 then 'unavailable' when quantity-item_quantity<=low_stock_threshold then 'low_stock' else 'available' end,updated_at=now() where variant_id=variant_row.id;
  end loop;
  insert into public.order_status_history(order_id,new_status,note,changed_by) values(created_order.id,'received','Order placed',v_customer_id);
  if offer_row.id is not null then insert into public.coupon_redemptions(offer_id,customer_id,order_id,discount_amount) values(offer_row.id,v_customer_id,created_order.id,discount_value); end if;
  insert into public.notifications(type,title,body,channel,status,related_entity_type,related_entity_id) values('new_order','New order received','A customer order is ready for review.','in_app','pending','order',created_order.id::text);
  return created_order;
end;
$$;

revoke all on function public.create_customer_order(jsonb,uuid,date,text,text,text,text,uuid,text) from public,anon;
grant execute on function public.create_customer_order(jsonb,uuid,date,text,text,text,text,uuid,text) to authenticated;
