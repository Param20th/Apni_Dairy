-- Complete the existing product-variant model without introducing a second
-- quantity table. Variants remain soft-deletable so schedules and orders keep
-- their references, while order items receive immutable display snapshots.

alter table public.product_variants
  add column if not exists is_default boolean not null default false;

with ranked as (
  select v.id,
         row_number() over (
           partition by v.product_id
           order by v.active desc, v.sort_position, v.created_at, v.id
         ) as position
  from public.product_variants as v
)
update public.product_variants as variant
set is_default = ranked.position = 1
from ranked
where ranked.id = variant.id;

create unique index if not exists product_variants_one_active_default_idx
  on public.product_variants(product_id)
  where is_default and active;

alter table public.order_items
  add column if not exists product_name_hi text,
  add column if not exists product_name_en text,
  add column if not exists pack_size numeric;

update public.order_items as item
set product_name_hi = coalesce(item.product_name_hi, product.name_hi),
    product_name_en = coalesce(item.product_name_en, product.name_en)
from public.products as product
where product.id = item.product_id
  and (item.product_name_hi is null or item.product_name_en is null);

update public.order_items as item
set pack_size = coalesce(item.pack_size, variant.pack_size),
    unit = coalesce(item.unit, variant.unit)
from public.product_variants as variant
where variant.id = item.variant_id
  and (item.pack_size is null or item.unit is null);

alter table public.order_items
  drop constraint if exists order_items_pack_size_check;
alter table public.order_items
  add constraint order_items_pack_size_check
  check (pack_size is null or pack_size > 0) not valid;
alter table public.order_items validate constraint order_items_pack_size_check;

create or replace function private.snapshot_order_item()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  product_row public.products;
  variant_row public.product_variants;
begin
  select * into product_row
  from public.products as product
  where product.id = new.product_id;

  if new.variant_id is not null then
    select * into variant_row
    from public.product_variants as variant
    where variant.id = new.variant_id
      and variant.product_id = new.product_id;
  end if;

  new.product_name_hi := coalesce(new.product_name_hi, product_row.name_hi);
  new.product_name_en := coalesce(new.product_name_en, product_row.name_en);
  new.pack_size := coalesce(new.pack_size, variant_row.pack_size);
  new.unit := coalesce(new.unit, variant_row.unit);
  return new;
end;
$$;

revoke all on function private.snapshot_order_item() from public, anon, authenticated;

drop trigger if exists order_items_snapshot_before_insert on public.order_items;
create trigger order_items_snapshot_before_insert
before insert on public.order_items
for each row execute function private.snapshot_order_item();

create or replace function private.refresh_product_stock_status(p_product_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.products as product
  set stock_status = case
        when exists (
          select 1
          from public.product_variants as variant
          join public.inventory as inventory on inventory.variant_id = variant.id
          where variant.product_id = p_product_id
            and variant.active
            and inventory.quantity > 0
            and inventory.availability = 'available'
        ) then 'available'
        when exists (
          select 1
          from public.product_variants as variant
          join public.inventory as inventory on inventory.variant_id = variant.id
          where variant.product_id = p_product_id
            and variant.active
            and inventory.quantity > 0
            and inventory.availability = 'low_stock'
        ) then 'limited'
        else 'unavailable'
      end,
      updated_at = now()
  where product.id = p_product_id;
end;
$$;

revoke all on function private.refresh_product_stock_status(uuid)
from public, anon, authenticated;

create or replace function private.sync_product_stock_status()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_product_id uuid;
begin
  if tg_table_name = 'inventory' then
    select variant.product_id into v_product_id
    from public.product_variants as variant
    where variant.id = coalesce(new.variant_id, old.variant_id);
  else
    v_product_id := coalesce(new.product_id, old.product_id);
  end if;

  if v_product_id is not null then
    perform private.refresh_product_stock_status(v_product_id);
  end if;
  return coalesce(new, old);
end;
$$;

revoke all on function private.sync_product_stock_status()
from public, anon, authenticated;

drop trigger if exists inventory_sync_product_stock_status on public.inventory;
create trigger inventory_sync_product_stock_status
after insert or update or delete on public.inventory
for each row execute function private.sync_product_stock_status();

drop trigger if exists variants_sync_product_stock_status on public.product_variants;
create trigger variants_sync_product_stock_status
after insert or update of active on public.product_variants
for each row execute function private.sync_product_stock_status();

create or replace function public.admin_replace_product_variants(
  p_product_id uuid,
  p_variants jsonb
)
returns setof public.product_variants
language plpgsql
security invoker
set search_path = ''
as $$
declare
  item jsonb;
  v_id uuid;
  v_existing public.product_variants;
  v_quantity numeric;
  v_unit text;
  v_input_unit text;
  v_price numeric;
  v_mrp numeric;
  v_stock numeric;
  v_threshold numeric;
  v_active boolean;
  v_available boolean;
  v_default boolean;
  v_default_count integer := 0;
  v_active_count integer := 0;
  v_position integer := 0;
  v_key text;
  v_seen_keys text[] := array[]::text[];
  v_touched_ids uuid[] := array[]::uuid[];
  v_default_variant public.product_variants;
begin
  if not private.has_admin_role(array['super_admin','operations','inventory_manager']) then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  if not exists (select 1 from public.products as product where product.id = p_product_id) then
    raise exception 'product not found' using errcode = 'P0002';
  end if;
  if jsonb_typeof(p_variants) <> 'array'
     or jsonb_array_length(p_variants) = 0
     or jsonb_array_length(p_variants) > 30 then
    raise exception 'at least one quantity option is required' using errcode = '22023';
  end if;

  -- Avoid transient conflicts with the one-default partial index while rows
  -- are synchronized in display order.
  update public.product_variants
  set is_default = false
  where product_id = p_product_id and is_default;

  for item in select value from jsonb_array_elements(p_variants) loop
    v_position := v_position + 1;
    v_id := nullif(trim(item->>'id'), '')::uuid;
    v_quantity := nullif(trim(item->>'quantity_value'), '')::numeric;
    v_input_unit := lower(trim(coalesce(item->>'unit', '')));
    v_price := nullif(trim(item->>'price'), '')::numeric;
    v_mrp := coalesce(nullif(trim(item->>'mrp'), '')::numeric, v_price);
    v_stock := coalesce(nullif(trim(item->>'stock'), '')::numeric, 0);
    v_threshold := coalesce(nullif(trim(item->>'low_stock_threshold'), '')::numeric, 0);
    v_active := coalesce((item->>'is_active')::boolean, true);
    v_available := coalesce((item->>'is_available')::boolean, true);
    v_default := coalesce((item->>'is_default')::boolean, false);

    if v_quantity is null or v_quantity <= 0 then
      raise exception 'quantity must be greater than zero' using errcode = '22023';
    end if;
    if v_price is null or v_price < 0 or v_mrp is null or v_mrp < v_price then
      raise exception 'price must be non-negative and must not exceed MRP' using errcode = '22023';
    end if;
    if v_stock < 0 or v_threshold < 0 then
      raise exception 'stock values must not be negative' using errcode = '22023';
    end if;

    case v_input_unit
      when 'ml' then v_unit := 'millilitre';
      when 'milliliter' then v_unit := 'millilitre';
      when 'millilitre' then v_unit := 'millilitre';
      when 'l' then v_unit := 'millilitre'; v_quantity := v_quantity * 1000;
      when 'liter' then v_unit := 'millilitre'; v_quantity := v_quantity * 1000;
      when 'litre' then v_unit := 'millilitre'; v_quantity := v_quantity * 1000;
      when 'g' then v_unit := 'gram';
      when 'gram' then v_unit := 'gram';
      when 'kg' then v_unit := 'gram'; v_quantity := v_quantity * 1000;
      when 'kilogram' then v_unit := 'gram'; v_quantity := v_quantity * 1000;
      when 'pc' then v_unit := 'piece';
      when 'pcs' then v_unit := 'piece';
      when 'piece' then v_unit := 'piece';
      when 'pack' then v_unit := 'pack';
      else
        if v_input_unit = '' then
          raise exception 'unit is required' using errcode = '22023';
        end if;
        v_unit := v_input_unit;
    end case;

    v_key := v_unit || ':' || v_quantity::text;
    if v_key = any(v_seen_keys) then
      raise exception 'duplicate quantity option: %', v_key using errcode = '23505';
    end if;
    v_seen_keys := array_append(v_seen_keys, v_key);

    if v_active then
      v_active_count := v_active_count + 1;
      if v_default then v_default_count := v_default_count + 1; end if;
    elsif v_default then
      raise exception 'the default quantity option must be active' using errcode = '22023';
    end if;

    if v_id is not null then
      select * into v_existing
      from public.product_variants as variant
      where variant.id = v_id and variant.product_id = p_product_id;
      if v_existing.id is null then
        raise exception 'quantity option does not belong to this product' using errcode = '42501';
      end if;
      if (v_existing.pack_size <> v_quantity or v_existing.unit <> v_unit or not v_active)
         and exists (
           select 1 from public.routines as routine
           where routine.variant_id = v_id and routine.status in ('active','paused')
         ) then
        raise exception 'quantity option is used by a recurring schedule' using errcode = '23503';
      end if;

      update public.product_variants as variant
      set unit = v_unit,
          pack_size = v_quantity,
          mrp = v_mrp,
          selling_price = v_price,
          active = v_active,
          is_default = v_default,
          sort_position = v_position,
          updated_at = now()
      where variant.id = v_id;
    else
      insert into public.product_variants(
        product_id, unit, pack_size, mrp, selling_price,
        active, is_default, sort_position
      ) values (
        p_product_id, v_unit, v_quantity, v_mrp, v_price,
        v_active, v_default, v_position
      ) returning id into v_id;
    end if;

    insert into public.inventory(variant_id, quantity, low_stock_threshold, availability)
    values (
      v_id, v_stock, v_threshold,
      case
        when not v_available then 'temporarily_unavailable'
        when v_stock = 0 then 'unavailable'
        when v_stock <= v_threshold then 'low_stock'
        else 'available'
      end
    )
    on conflict (variant_id) do update
    set quantity = excluded.quantity,
        low_stock_threshold = excluded.low_stock_threshold,
        availability = excluded.availability,
        updated_at = now();

    v_touched_ids := array_append(v_touched_ids, v_id);
  end loop;

  if v_active_count = 0 then
    raise exception 'at least one active quantity option is required' using errcode = '22023';
  end if;
  if v_default_count <> 1 then
    raise exception 'exactly one active quantity option must be the default' using errcode = '22023';
  end if;
  if exists (
    select 1
    from public.product_variants as variant
    join public.routines as routine on routine.variant_id = variant.id
    where variant.product_id = p_product_id
      and variant.active
      and not (variant.id = any(v_touched_ids))
      and routine.status in ('active','paused')
  ) then
    raise exception 'a removed quantity option is used by a recurring schedule' using errcode = '23503';
  end if;

  update public.product_variants as variant
  set active = false, is_default = false, updated_at = now()
  where variant.product_id = p_product_id
    and not (variant.id = any(v_touched_ids));

  select * into v_default_variant
  from public.product_variants as variant
  where variant.product_id = p_product_id and variant.active and variant.is_default;

  update public.products
  set size = v_default_variant.pack_size,
      unit = v_default_variant.unit,
      price = v_default_variant.selling_price,
      mrp = v_default_variant.mrp,
      updated_at = now()
  where id = p_product_id;

  perform private.refresh_product_stock_status(p_product_id);

  return query
  select variant.*
  from public.product_variants as variant
  where variant.product_id = p_product_id and variant.active
  order by variant.sort_position, variant.created_at;
end;
$$;

revoke all on function public.admin_replace_product_variants(uuid, jsonb)
from public, anon;
grant execute on function public.admin_replace_product_variants(uuid, jsonb)
to authenticated;

create or replace function public.admin_set_variant_availability(
  p_variant_id uuid,
  p_available boolean
)
returns public.inventory
language plpgsql
security invoker
set search_path = ''
as $$
declare
  result public.inventory;
begin
  if not private.has_admin_role(array['super_admin','operations','inventory_manager']) then
    raise exception 'not authorized' using errcode = '42501';
  end if;

  update public.inventory as inventory
  set availability = case
        when not p_available then 'temporarily_unavailable'
        when inventory.quantity = 0 then 'unavailable'
        when inventory.quantity <= inventory.low_stock_threshold then 'low_stock'
        else 'available'
      end,
      updated_at = now()
  where inventory.variant_id = p_variant_id
  returning * into result;

  if result.variant_id is null then
    raise exception 'inventory not found' using errcode = 'P0002';
  end if;
  return result;
end;
$$;

revoke all on function public.admin_set_variant_availability(uuid, boolean)
from public, anon;
grant execute on function public.admin_set_variant_availability(uuid, boolean)
to authenticated;

create or replace function public.admin_set_product_availability(
  p_product_id uuid,
  p_available boolean
)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if not private.has_admin_role(array['super_admin','operations','inventory_manager']) then
    raise exception 'not authorized' using errcode = '42501';
  end if;

  update public.inventory as inventory
  set availability = case
        when not p_available then 'temporarily_unavailable'
        when inventory.quantity = 0 then 'unavailable'
        when inventory.quantity <= inventory.low_stock_threshold then 'low_stock'
        else 'available'
      end,
      updated_at = now()
  from public.product_variants as variant
  where variant.id = inventory.variant_id
    and variant.product_id = p_product_id
    and variant.active;

  perform private.refresh_product_stock_status(p_product_id);
end;
$$;

revoke all on function public.admin_set_product_availability(uuid, boolean)
from public, anon;
grant execute on function public.admin_set_product_availability(uuid, boolean)
to authenticated;

do $$
declare
  product_id uuid;
begin
  for product_id in select id from public.products loop
    perform private.refresh_product_stock_status(product_id);
  end loop;
end;
$$;
