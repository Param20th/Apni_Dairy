-- Consolidate customer/admin SELECT paths to avoid duplicate permissive RLS
-- policies while retaining separate write authorization.

drop policy if exists admin_users_self_read on public.admin_users;
drop policy if exists admin_users_super_admin_all on public.admin_users;
create policy admin_users_authorized_read on public.admin_users
  for select to authenticated
  using (
    user_id = (select auth.uid())
    or (select private.has_admin_role(array['super_admin']))
  );
create policy admin_users_super_admin_insert on public.admin_users
  for insert to authenticated
  with check ((select private.has_admin_role(array['super_admin'])));
create policy admin_users_super_admin_update on public.admin_users
  for update to authenticated
  using ((select private.has_admin_role(array['super_admin'])))
  with check ((select private.has_admin_role(array['super_admin'])));
create policy admin_users_super_admin_delete on public.admin_users
  for delete to authenticated
  using ((select private.has_admin_role(array['super_admin'])));

drop policy if exists categories_customer_read on public.categories;
drop policy if exists categories_admin_all on public.categories;
create policy categories_customer_or_admin_read on public.categories
  for select to authenticated
  using (
    active
    or (select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager']))
  );
create policy categories_public_read on public.categories
  for select to anon using (active);
create policy categories_admin_insert on public.categories
  for insert to authenticated
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy categories_admin_update on public.categories
  for update to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])))
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy categories_admin_delete on public.categories
  for delete to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));

drop policy if exists active_products_read on public.products;
drop policy if exists products_admin_all on public.products;
create policy products_customer_or_admin_read on public.products
  for select to authenticated
  using (
    active
    or (select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager']))
  );
create policy products_admin_insert on public.products
  for insert to authenticated
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy products_admin_update on public.products
  for update to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])))
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy products_admin_delete on public.products
  for delete to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));

drop policy if exists product_images_customer_read on public.product_images;
drop policy if exists product_images_admin_all on public.product_images;
create policy product_images_customer_or_admin_read on public.product_images
  for select to authenticated
  using (
    exists (select 1 from public.products p where p.id = product_id and p.active)
    or (select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager']))
  );
create policy product_images_public_read on public.product_images
  for select to anon
  using (exists (select 1 from public.products p where p.id = product_id and p.active));
create policy product_images_admin_insert on public.product_images
  for insert to authenticated
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy product_images_admin_update on public.product_images
  for update to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])))
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy product_images_admin_delete on public.product_images
  for delete to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));

drop policy if exists product_variants_customer_read on public.product_variants;
drop policy if exists product_variants_admin_all on public.product_variants;
create policy product_variants_customer_or_admin_read on public.product_variants
  for select to authenticated
  using (
    (active and exists (select 1 from public.products p where p.id = product_id and p.active))
    or (select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager']))
  );
create policy product_variants_public_read on public.product_variants
  for select to anon
  using (active and exists (select 1 from public.products p where p.id = product_id and p.active));
create policy product_variants_admin_insert on public.product_variants
  for insert to authenticated
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy product_variants_admin_update on public.product_variants
  for update to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])))
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy product_variants_admin_delete on public.product_variants
  for delete to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));

drop policy if exists inventory_customer_read on public.inventory;
drop policy if exists inventory_admin_read on public.inventory;
create policy inventory_customer_or_admin_read on public.inventory
  for select to authenticated
  using (
    exists (
      select 1 from public.product_variants v
      join public.products p on p.id = v.product_id
      where v.id = variant_id and v.active and p.active
    )
    or (select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager']))
  );
create policy inventory_public_read on public.inventory
  for select to anon
  using (exists (
    select 1 from public.product_variants v
    join public.products p on p.id = v.product_id
    where v.id = variant_id and v.active and p.active
  ));

drop policy if exists product_sources_customer_read on public.product_sources;
drop policy if exists product_sources_admin_all on public.product_sources;
create policy product_sources_customer_or_admin_read on public.product_sources
  for select to authenticated
  using (
    exists (select 1 from public.products p where p.id = product_id and p.active)
    or (select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager']))
  );
create policy product_sources_public_read on public.product_sources
  for select to anon
  using (exists (select 1 from public.products p where p.id = product_id and p.active));
create policy product_sources_admin_insert on public.product_sources
  for insert to authenticated
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy product_sources_admin_update on public.product_sources
  for update to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])))
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy product_sources_admin_delete on public.product_sources
  for delete to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
