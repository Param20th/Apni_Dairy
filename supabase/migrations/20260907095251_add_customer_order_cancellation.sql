create or replace function public.cancel_customer_order(
  p_order_id uuid,
  p_reason text default 'Cancelled by customer'
)
returns public.orders
language plpgsql
security definer
set search_path=''
as $$
declare
  v_customer_id uuid := (select auth.uid());
  old_order public.orders;
  cancelled_order public.orders;
begin
  if v_customer_id is null then
    raise exception 'authentication required' using errcode='42501';
  end if;

  select * into old_order
  from public.orders o
  where o.id=p_order_id and o.customer_id=v_customer_id
  for update;

  if old_order.id is null then
    raise exception 'order not found' using errcode='P0002';
  end if;
  if old_order.status='cancelled' then
    return old_order;
  end if;
  if old_order.status not in ('received','confirmed') then
    raise exception 'order can no longer be cancelled' using errcode='22023';
  end if;

  update public.orders
  set status='cancelled',
      cancellation_reason=coalesce(
        nullif(trim(p_reason),''),
        'Cancelled by customer'
      ),
      updated_at=now()
  where id=p_order_id
  returning * into cancelled_order;

  update public.inventory i
  set quantity=i.quantity+oi.quantity,
      availability=case
        when i.quantity+oi.quantity<=i.low_stock_threshold then 'low_stock'
        else 'available'
      end,
      updated_at=now()
  from public.order_items oi
  where oi.order_id=p_order_id and oi.variant_id=i.variant_id;

  insert into public.order_status_history(
    order_id,previous_status,new_status,note,changed_by
  ) values (
    p_order_id,old_order.status,'cancelled',
    cancelled_order.cancellation_reason,v_customer_id
  );

  insert into public.notifications(
    customer_id,type,title,body,channel,status,
    related_entity_type,related_entity_id
  ) values (
    v_customer_id,'order_cancelled','Order cancelled',
    'Your order has been cancelled.','in_app','pending',
    'order',p_order_id::text
  );

  return cancelled_order;
end;
$$;

revoke all on function public.cancel_customer_order(uuid,text)
  from public,anon;
grant execute on function public.cancel_customer_order(uuid,text)
  to authenticated;
