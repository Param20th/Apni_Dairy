-- Complete operational control-centre foundation. No demo/business rows are created.

alter table public.products
  add column if not exists archived_at timestamptz,
  add column if not exists supports_one_time boolean not null default true,
  add column if not exists supports_schedule boolean not null default true,
  add column if not exists min_order_quantity numeric(10,3) not null default 1 check (min_order_quantity > 0),
  add column if not exists max_order_quantity numeric(10,3) check (max_order_quantity is null or max_order_quantity > 0),
  add column if not exists max_daily_quantity numeric(12,3) check (max_daily_quantity is null or max_daily_quantity >= 0);

alter table public.customers
  add column if not exists status text not null default 'active' check (status in ('active','paused','blocked')),
  add column if not exists blocked_reason text;

alter table public.addresses add column if not exists postal_code text;

alter table public.orders
  add column if not exists customer_note text,
  add column if not exists admin_note text,
  add column if not exists assigned_delivery_person text,
  add column if not exists cancellation_reason text,
  add column if not exists client_request_id uuid,
  add column if not exists coupon_code text;

create unique index if not exists orders_customer_request_unique
  on public.orders(customer_id, client_request_id) where client_request_id is not null;
create index if not exists orders_created_status_idx on public.orders(created_at desc, status);

create table if not exists public.order_status_history (
  id bigint generated always as identity primary key,
  order_id uuid not null references public.orders(id) on delete cascade,
  previous_status text,
  new_status text not null,
  note text,
  changed_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
create index if not exists order_status_history_order_idx on public.order_status_history(order_id, created_at);

create table if not exists public.schedule_occurrences (
  id uuid primary key default gen_random_uuid(),
  routine_id uuid not null references public.routines(id) on delete restrict,
  delivery_date date not null,
  delivery_window text not null check (delivery_window in ('morning','evening')),
  quantity numeric(12,3) not null check (quantity > 0),
  status text not null default 'planned' check (status in ('planned','generated','skipped','cancelled')),
  order_id uuid references public.orders(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(routine_id, delivery_date, delivery_window)
);
create index if not exists schedule_occurrences_date_status_idx on public.schedule_occurrences(delivery_date, status);

create table if not exists public.offers (
  id uuid primary key default gen_random_uuid(),
  code text unique,
  title_hi text not null check (length(trim(title_hi)) > 0),
  title_en text not null check (length(trim(title_en)) > 0),
  description_hi text,
  description_en text,
  image_path text,
  offer_type text not null check (offer_type in ('percentage','fixed','banner','announcement','popup')),
  discount_value numeric(10,2) not null default 0 check (discount_value >= 0),
  minimum_order_value numeric(10,2) not null default 0 check (minimum_order_value >= 0),
  maximum_discount numeric(10,2) check (maximum_discount is null or maximum_discount >= 0),
  starts_at timestamptz not null,
  ends_at timestamptz not null check (ends_at > starts_at),
  usage_limit integer check (usage_limit is null or usage_limit > 0),
  per_customer_limit integer not null default 1 check (per_customer_limit > 0),
  active boolean not null default true,
  priority integer not null default 0,
  target_page text,
  target_group text,
  popup_frequency text check (popup_frequency is null or popup_frequency in ('session','customer','always')),
  button_label_hi text,
  button_label_en text,
  button_destination text,
  combinable boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.offer_targets (
  offer_id uuid not null references public.offers(id) on delete cascade,
  product_id uuid references public.products(id) on delete cascade,
  category_id uuid references public.categories(id) on delete cascade,
  primary key (offer_id, product_id, category_id),
  check (product_id is not null or category_id is not null)
);

create table if not exists public.coupon_redemptions (
  id uuid primary key default gen_random_uuid(),
  offer_id uuid not null references public.offers(id) on delete restrict,
  customer_id uuid not null references public.customers(id) on delete restrict,
  order_id uuid not null unique references public.orders(id) on delete restrict,
  discount_amount numeric(10,2) not null check (discount_amount >= 0),
  created_at timestamptz not null default now()
);
create index if not exists coupon_redemptions_offer_customer_idx on public.coupon_redemptions(offer_id, customer_id);

create table if not exists public.content_blocks (
  key text primary key check (key ~ '^[a-z0-9_]+$'),
  title text not null,
  value_hi text not null default '',
  value_en text not null default '',
  placement text not null,
  active boolean not null default true,
  updated_by uuid references public.admin_users(user_id) on delete set null,
  updated_at timestamptz not null default now()
);

create table if not exists public.app_settings (
  key text primary key check (key ~ '^[a-z0-9_]+$'),
  value jsonb not null,
  previous_value jsonb,
  updated_by uuid references public.admin_users(user_id) on delete set null,
  updated_at timestamptz not null default now()
);

create table if not exists public.service_areas (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  postal_code text not null unique,
  delivery_charge numeric(10,2) not null default 0 check (delivery_charge >= 0),
  minimum_order numeric(10,2) not null default 0 check (minimum_order >= 0),
  active boolean not null default true,
  notice_hi text,
  notice_en text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.delivery_slots (
  id uuid primary key default gen_random_uuid(),
  name_hi text not null,
  name_en text not null,
  slot_type text not null check (slot_type in ('morning','evening')),
  start_time time not null,
  end_time time not null check (end_time > start_time),
  maximum_orders integer check (maximum_orders is null or maximum_orders > 0),
  active boolean not null default true,
  sort_position integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.closure_dates (
  date date primary key,
  notice_hi text not null,
  notice_en text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid references public.customers(id) on delete cascade,
  type text not null,
  title text not null,
  body text not null,
  channel text not null default 'in_app' check (channel in ('in_app','sms','whatsapp','email')),
  status text not null default 'pending' check (status in ('pending','sent','failed','read')),
  related_entity_type text,
  related_entity_id text,
  sent_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists notifications_customer_created_idx on public.notifications(customer_id, created_at desc);

alter table public.payments
  add column if not exists payment_method text,
  add column if not exists notes text,
  add column if not exists recorded_by uuid references public.admin_users(user_id) on delete set null;

-- All exposed operational tables use RLS.
alter table public.order_status_history enable row level security;
alter table public.schedule_occurrences enable row level security;
alter table public.offers enable row level security;
alter table public.offer_targets enable row level security;
alter table public.coupon_redemptions enable row level security;
alter table public.content_blocks enable row level security;
alter table public.app_settings enable row level security;
alter table public.service_areas enable row level security;
alter table public.delivery_slots enable row level security;
alter table public.closure_dates enable row level security;
alter table public.notifications enable row level security;

create policy order_history_owner_or_admin_read on public.order_status_history for select to authenticated using (
  exists (select 1 from public.orders o where o.id=order_id and (o.customer_id=(select auth.uid()) or (select private.has_admin_role(null))))
);
create policy schedule_occurrences_owner_or_admin_read on public.schedule_occurrences for select to authenticated using (
  exists (select 1 from public.routines r where r.id=routine_id and (r.customer_id=(select auth.uid()) or (select private.has_admin_role(null))))
);
create policy schedule_occurrences_admin_all on public.schedule_occurrences for all to authenticated
  using ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])))
  with check ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])));
create policy offers_public_active_read on public.offers for select to anon, authenticated using (active and starts_at <= now() and ends_at > now());
create policy offers_admin_all on public.offers for all to authenticated using ((select private.has_admin_role(array['super_admin','operations']))) with check ((select private.has_admin_role(array['super_admin','operations'])));
create policy offer_targets_public_read on public.offer_targets for select to anon, authenticated using (exists(select 1 from public.offers o where o.id=offer_id and o.active and o.starts_at<=now() and o.ends_at>now()));
create policy offer_targets_admin_all on public.offer_targets for all to authenticated using ((select private.has_admin_role(array['super_admin','operations']))) with check ((select private.has_admin_role(array['super_admin','operations'])));
create policy redemptions_owner_or_admin_read on public.coupon_redemptions for select to authenticated using (customer_id=(select auth.uid()) or (select private.has_admin_role(array['super_admin','operations','customer_support'])));
create policy content_public_read on public.content_blocks for select to anon, authenticated using (active);
create policy content_admin_all on public.content_blocks for all to authenticated using ((select private.has_admin_role(array['super_admin','operations']))) with check ((select private.has_admin_role(array['super_admin','operations'])));
create policy settings_public_safe_read on public.app_settings for select to anon, authenticated using (key in ('appearance','homepage_layout','contact','business_hours','notification_preferences'));
create policy settings_admin_all on public.app_settings for all to authenticated using ((select private.has_admin_role(array['super_admin','operations']))) with check ((select private.has_admin_role(array['super_admin','operations'])));
create policy areas_public_read on public.service_areas for select to anon, authenticated using (active);
create policy areas_admin_all on public.service_areas for all to authenticated using ((select private.has_admin_role(array['super_admin','operations','delivery_manager']))) with check ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])));
create policy slots_public_read on public.delivery_slots for select to anon, authenticated using (active);
create policy slots_admin_all on public.delivery_slots for all to authenticated using ((select private.has_admin_role(array['super_admin','operations','delivery_manager']))) with check ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])));
create policy closures_public_read on public.closure_dates for select to anon, authenticated using (true);
create policy closures_admin_all on public.closure_dates for all to authenticated using ((select private.has_admin_role(array['super_admin','operations','delivery_manager']))) with check ((select private.has_admin_role(array['super_admin','operations','delivery_manager'])));
create policy notifications_owner_or_admin_read on public.notifications for select to authenticated using (customer_id=(select auth.uid()) or (select private.has_admin_role(null)));
create policy notifications_admin_all on public.notifications for all to authenticated using ((select private.has_admin_role(array['super_admin','operations','customer_support']))) with check ((select private.has_admin_role(array['super_admin','operations','customer_support'])));

grant select on public.order_status_history, public.schedule_occurrences, public.coupon_redemptions, public.notifications to authenticated;
grant select on public.offers, public.offer_targets, public.content_blocks, public.app_settings, public.service_areas, public.delivery_slots, public.closure_dates to anon, authenticated;
grant insert, update, delete on public.schedule_occurrences, public.offers, public.offer_targets, public.content_blocks, public.app_settings, public.service_areas, public.delivery_slots, public.closure_dates, public.notifications to authenticated;
grant insert on public.order_status_history, public.coupon_redemptions to authenticated;
grant update on public.customers, public.payments to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- Admin image buckets; MIME type and 5 MB limits are enforced by Storage.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
 ('offer-images','offer-images',true,5242880,array['image/jpeg','image/png','image/webp']),
 ('brand-assets','brand-assets',true,5242880,array['image/jpeg','image/png','image/webp','image/x-icon'])
on conflict(id) do update set public=excluded.public,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;

create policy admin_media_select on storage.objects for select to authenticated using (bucket_id in ('product-images','source-images','offer-images','brand-assets') and (select private.has_admin_role(null)));
create policy admin_media_insert on storage.objects for insert to authenticated with check (bucket_id in ('offer-images','brand-assets') and (select private.has_admin_role(array['super_admin','operations'])));
create policy admin_media_update on storage.objects for update to authenticated using (bucket_id in ('offer-images','brand-assets') and (select private.has_admin_role(array['super_admin','operations']))) with check (bucket_id in ('offer-images','brand-assets') and (select private.has_admin_role(array['super_admin','operations'])));
create policy admin_media_delete on storage.objects for delete to authenticated using (bucket_id in ('offer-images','brand-assets') and (select private.has_admin_role(array['super_admin','operations'])));

create or replace function public.admin_adjust_inventory(p_variant_id uuid,p_quantity_change numeric,p_reason text,p_note text default null)
returns public.inventory language plpgsql security invoker set search_path='' as $$
begin
  return private.adjust_inventory(p_variant_id,p_quantity_change,p_reason,p_note);
end; $$;
revoke all on function public.admin_adjust_inventory(uuid,numeric,text,text) from public,anon;
grant execute on function public.admin_adjust_inventory(uuid,numeric,text,text) to authenticated;

create or replace function public.admin_update_order(p_order_id uuid,p_status text default null,p_payment_status text default null,p_admin_note text default null,p_delivery_person text default null,p_cancellation_reason text default null)
returns public.orders language plpgsql security invoker set search_path='' as $$
declare old_row public.orders; new_row public.orders; current_admin uuid := (select auth.uid());
begin
  if not private.has_admin_role(array['super_admin','operations','delivery_manager']) then raise exception 'not authorized' using errcode='42501'; end if;
  select * into old_row from public.orders where id=p_order_id for update;
  if old_row.id is null then raise exception 'order not found' using errcode='P0002'; end if;
  if p_status is not null and p_status not in ('received','confirmed','preparing','out_for_delivery','delivered','cancelled','failed_delivery') then raise exception 'invalid status' using errcode='22023'; end if;
  if p_payment_status is not null and p_payment_status not in ('pending','paid','failed','refunded','partially_refunded') then raise exception 'invalid payment status' using errcode='22023'; end if;
  update public.orders set status=coalesce(p_status,status),payment_status=coalesce(p_payment_status,payment_status),admin_note=coalesce(p_admin_note,admin_note),assigned_delivery_person=coalesce(p_delivery_person,assigned_delivery_person),cancellation_reason=case when p_status='cancelled' then p_cancellation_reason else cancellation_reason end,updated_at=now() where id=p_order_id returning * into new_row;
  if p_status is not null and p_status is distinct from old_row.status then insert into public.order_status_history(order_id,previous_status,new_status,note,changed_by) values(p_order_id,old_row.status,p_status,p_admin_note,current_admin); end if;
  insert into public.admin_activity_logs(admin_user_id,action,entity_type,entity_id,details) values(current_admin,'order.updated','order',p_order_id::text,jsonb_build_object('previous_status',old_row.status,'new_status',new_row.status,'payment_status',new_row.payment_status));
  return new_row;
end; $$;
revoke all on function public.admin_update_order(uuid,text,text,text,text,text) from public,anon;
grant execute on function public.admin_update_order(uuid,text,text,text,text,text) to authenticated;

create or replace function public.admin_overview_metrics()
returns jsonb language plpgsql stable security invoker set search_path='' as $$
declare business_date date := timezone('Asia/Kolkata',now())::date; month_start date := date_trunc('month',timezone('Asia/Kolkata',now()))::date;
begin
 if not private.has_admin_role(null) then raise exception 'not authorized' using errcode='42501'; end if;
 return jsonb_build_object(
  'business_date',business_date,
  'today_orders',(select count(*) from public.orders where (created_at at time zone 'Asia/Kolkata')::date=business_date),
  'pending_orders',(select count(*) from public.orders where status='received'),
  'confirmed_orders',(select count(*) from public.orders where status='confirmed'),
  'out_for_delivery_orders',(select count(*) from public.orders where status='out_for_delivery'),
  'completed_orders',(select count(*) from public.orders where status='delivered'),
  'cancelled_orders',(select count(*) from public.orders where status='cancelled'),
  'today_revenue',(select coalesce(sum(total),0) from public.orders where (created_at at time zone 'Asia/Kolkata')::date=business_date and payment_status='paid'),
  'monthly_revenue',(select coalesce(sum(total),0) from public.orders where (created_at at time zone 'Asia/Kolkata')::date>=month_start and payment_status='paid'),
  'scheduled_deliveries',(select count(*) from public.routines where status='active'),
  'low_stock',(select count(*) from public.inventory where quantity>0 and quantity<=low_stock_threshold),
  'out_of_stock',(select count(*) from public.inventory where quantity=0 or availability in ('unavailable','temporarily_unavailable')),
  'active_customers',(select count(*) from public.customers where status='active')
 );
end; $$;

-- Realtime sends rows only when RLS allows the subscriber to select them.
do $$ begin
 if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='orders') then alter publication supabase_realtime add table public.orders; end if;
 if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='routines') then alter publication supabase_realtime add table public.routines; end if;
 if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='inventory') then alter publication supabase_realtime add table public.inventory; end if;
end $$;
