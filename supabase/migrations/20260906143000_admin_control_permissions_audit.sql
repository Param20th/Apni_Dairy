-- Close operational permission gaps and add automatic immutable audit entries.

alter table public.offer_targets drop constraint if exists offer_targets_pkey;
alter table public.offer_targets add column if not exists id uuid default gen_random_uuid();
alter table public.offer_targets alter column id set not null;
alter table public.offer_targets add primary key (id);
create unique index if not exists offer_targets_product_unique on public.offer_targets(offer_id,product_id) where product_id is not null;
create unique index if not exists offer_targets_category_unique on public.offer_targets(offer_id,category_id) where category_id is not null;

create policy customers_admin_update on public.customers for update to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','customer_support'])))
  with check ((select private.has_admin_role(array['super_admin','operations','customer_support'])));
create policy payments_admin_insert on public.payments for insert to authenticated
  with check ((select private.has_admin_role(array['super_admin','operations','customer_support'])));
create policy payments_admin_update on public.payments for update to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','customer_support'])))
  with check ((select private.has_admin_role(array['super_admin','operations','customer_support'])));
create policy admin_activity_insert_own on public.admin_activity_logs for insert to authenticated
  with check (admin_user_id=(select auth.uid()) and (select private.has_admin_role(null)));
grant insert on public.admin_activity_logs to authenticated;
grant insert,update on public.payments to authenticated;

create or replace function private.audit_admin_change()
returns trigger language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); entity text; action_name text;
begin
  if actor is null or not private.has_admin_role(null) then return coalesce(new,old); end if;
  entity := tg_table_name;
  action_name := entity || '.' || lower(tg_op);
  insert into public.admin_activity_logs(admin_user_id,action,entity_type,entity_id,details)
  values(actor,action_name,entity,coalesce(to_jsonb(new)->>'id',to_jsonb(old)->>'id',to_jsonb(new)->>'key',to_jsonb(old)->>'key'),jsonb_build_object('previous',case when tg_op='INSERT' then null else to_jsonb(old) end,'new',case when tg_op='DELETE' then null else to_jsonb(new) end));
  return coalesce(new,old);
end; $$;
revoke all on function private.audit_admin_change() from public,anon,authenticated;

do $$ declare table_name text; begin
  foreach table_name in array array['products','categories','product_variants','product_images','offers','content_blocks','app_settings','service_areas','delivery_slots','payments'] loop
    execute format('drop trigger if exists audit_admin_change on public.%I',table_name);
    execute format('create trigger audit_admin_change after insert or update or delete on public.%I for each row execute function private.audit_admin_change()',table_name);
  end loop;
end $$;
