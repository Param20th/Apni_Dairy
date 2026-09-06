
create index if not exists customer_notes_created_by_idx
  on public.customer_notes(created_by);
create index if not exists order_items_variant_idx
  on public.order_items(variant_id)
  where variant_id is not null;
create index if not exists orders_address_idx
  on public.orders(address_id)
  where address_id is not null;

drop policy if exists customers_own_select on public.customers;
drop policy if exists customers_admin_read on public.customers;
create policy customers_owner_or_admin_read on public.customers
  for select to authenticated
  using (
    id = (select auth.uid())
    or (select private.has_admin_role(array['super_admin','operations','customer_support']))
  );

drop policy if exists addresses_own_all on public.addresses;
drop policy if exists addresses_admin_read on public.addresses;
create policy addresses_owner_or_admin_read on public.addresses
  for select to authenticated
  using (
    customer_id = (select auth.uid())
    or (select private.has_admin_role(array['super_admin','operations','delivery_manager','customer_support']))
  );
create policy addresses_owner_insert on public.addresses
  for insert to authenticated
  with check (customer_id = (select auth.uid()));
create policy addresses_owner_update on public.addresses
  for update to authenticated
  using (customer_id = (select auth.uid()))
  with check (customer_id = (select auth.uid()));
create policy addresses_owner_delete on public.addresses
  for delete to authenticated
  using (customer_id = (select auth.uid()));

drop policy if exists routines_own_all on public.routines;
drop policy if exists routines_admin_read on public.routines;
drop policy if exists routines_admin_update on public.routines;
create policy routines_owner_or_admin_read on public.routines
  for select to authenticated
  using (
    customer_id = (select auth.uid())
    or (select private.has_admin_role(array['super_admin','operations','delivery_manager','customer_support']))
  );
create policy routines_owner_insert on public.routines
  for insert to authenticated
  with check (customer_id = (select auth.uid()));
create policy routines_owner_or_admin_update on public.routines
  for update to authenticated
  using (
    customer_id = (select auth.uid())
    or (select private.has_admin_role(array['super_admin','operations','delivery_manager']))
  )
  with check (
    customer_id = (select auth.uid())
    or (select private.has_admin_role(array['super_admin','operations','delivery_manager']))
  );
create policy routines_owner_delete on public.routines
  for delete to authenticated
  using (customer_id = (select auth.uid()));

drop policy if exists overrides_own_all on public.routine_overrides;
drop policy if exists overrides_admin_read on public.routine_overrides;
create policy overrides_owner_or_admin_read on public.routine_overrides
  for select to authenticated
  using (
    exists (
      select 1 from public.routines r
      where r.id = routine_id and (
        r.customer_id = (select auth.uid())
        or (select private.has_admin_role(array['super_admin','operations','delivery_manager','customer_support']))
      )
    )
  );
create policy overrides_owner_or_admin_insert on public.routine_overrides
  for insert to authenticated
  with check (
    exists (
      select 1 from public.routines r
      where r.id = routine_id and (
        r.customer_id = (select auth.uid())
        or (select private.has_admin_role(array['super_admin','operations','delivery_manager']))
      )
    )
  );
create policy overrides_owner_or_admin_update on public.routine_overrides
  for update to authenticated
  using (
    exists (
      select 1 from public.routines r
      where r.id = routine_id and (
        r.customer_id = (select auth.uid())
        or (select private.has_admin_role(array['super_admin','operations','delivery_manager']))
      )
    )
  )
  with check (
    exists (
      select 1 from public.routines r
      where r.id = routine_id and (
        r.customer_id = (select auth.uid())
        or (select private.has_admin_role(array['super_admin','operations','delivery_manager']))
      )
    )
  );
create policy overrides_owner_or_admin_delete on public.routine_overrides
  for delete to authenticated
  using (
    exists (
      select 1 from public.routines r
      where r.id = routine_id and (
        r.customer_id = (select auth.uid())
        or (select private.has_admin_role(array['super_admin','operations','delivery_manager']))
      )
    )
  );

drop policy if exists orders_own_select on public.orders;
drop policy if exists orders_admin_read on public.orders;
create policy orders_owner_or_admin_read on public.orders
  for select to authenticated
  using (
    customer_id = (select auth.uid())
    or (select private.has_admin_role(array['super_admin','operations','delivery_manager','customer_support']))
  );
drop policy if exists orders_own_insert on public.orders;
drop policy if exists orders_admin_insert on public.orders;
create policy orders_owner_or_admin_insert on public.orders
  for insert to authenticated
  with check (
    customer_id = (select auth.uid())
    or (select private.has_admin_role(array['super_admin','operations','delivery_manager']))
  );

drop policy if exists order_items_own_select on public.order_items;
drop policy if exists order_items_admin_read on public.order_items;
create policy order_items_owner_or_admin_read on public.order_items
  for select to authenticated
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_id and (
        o.customer_id = (select auth.uid())
        or (select private.has_admin_role(array['super_admin','operations','delivery_manager','customer_support']))
      )
    )
  );
drop policy if exists order_items_own_insert on public.order_items;
drop policy if exists order_items_admin_insert on public.order_items;
create policy order_items_owner_or_admin_insert on public.order_items
  for insert to authenticated
  with check (
    exists (
      select 1 from public.orders o
      where o.id = order_id and (
        o.customer_id = (select auth.uid())
        or (select private.has_admin_role(array['super_admin','operations','delivery_manager']))
      )
    )
  );

drop policy if exists deliveries_own_select on public.deliveries;
drop policy if exists deliveries_admin_read on public.deliveries;
create policy deliveries_owner_or_admin_read on public.deliveries
  for select to authenticated
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_id and (
        o.customer_id = (select auth.uid())
        or (select private.has_admin_role(array['super_admin','operations','delivery_manager','customer_support']))
      )
    )
  );

drop policy if exists accounts_own_select on public.monthly_accounts;
drop policy if exists monthly_accounts_admin_read on public.monthly_accounts;
create policy monthly_accounts_owner_or_admin_read on public.monthly_accounts
  for select to authenticated
  using (
    customer_id = (select auth.uid())
    or (select private.has_admin_role(array['super_admin','operations','customer_support']))
  );

drop policy if exists payments_own_select on public.payments;
drop policy if exists payments_admin_read on public.payments;
create policy payments_owner_or_admin_read on public.payments
  for select to authenticated
  using (
    customer_id = (select auth.uid())
    or (select private.has_admin_role(array['super_admin','operations','customer_support']))
  );
