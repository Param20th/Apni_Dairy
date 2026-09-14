-- Treat 1 L and 1000 ml (and 1 kg / 1000 g) as the same physical pack size
-- when protecting variants referenced by recurring schedules.
create or replace function private.variant_quantity_key(
  p_quantity numeric,
  p_unit text
)
returns text
language sql
immutable
strict
set search_path = ''
as $$
  select case lower(trim(p_unit))
    when 'l' then 'millilitre:' || (p_quantity * 1000)::text
    when 'liter' then 'millilitre:' || (p_quantity * 1000)::text
    when 'litre' then 'millilitre:' || (p_quantity * 1000)::text
    when 'ml' then 'millilitre:' || p_quantity::text
    when 'milliliter' then 'millilitre:' || p_quantity::text
    when 'millilitre' then 'millilitre:' || p_quantity::text
    when 'kg' then 'gram:' || (p_quantity * 1000)::text
    when 'kilogram' then 'gram:' || (p_quantity * 1000)::text
    when 'g' then 'gram:' || p_quantity::text
    when 'gram' then 'gram:' || p_quantity::text
    when 'pc' then 'piece:' || p_quantity::text
    when 'pcs' then 'piece:' || p_quantity::text
    else lower(trim(p_unit)) || ':' || p_quantity::text
  end;
$$;

revoke all on function private.variant_quantity_key(numeric, text)
from public, anon, authenticated;

do $$
declare
  function_definition text;
  old_fragment text := $old$if (v_existing.pack_size <> v_quantity or v_existing.unit <> v_unit or not v_active)$old$;
  new_fragment text := $new$if (private.variant_quantity_key(v_existing.pack_size, v_existing.unit) <>
          private.variant_quantity_key(v_quantity, v_unit) or not v_active)$new$;
begin
  select pg_get_functiondef(
    'public.admin_replace_product_variants(uuid,jsonb)'::regprocedure
  ) into function_definition;

  if strpos(function_definition, old_fragment) = 0 then
    raise exception 'Unexpected product variant function definition; refusing unsafe rewrite';
  end if;

  execute replace(function_definition, old_fragment, new_fragment);
end;
$$;
