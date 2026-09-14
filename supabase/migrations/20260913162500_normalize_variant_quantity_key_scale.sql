-- Treat numerically equivalent package quantities as the same option even when
-- PostgreSQL preserves different numeric display scales (for example 1000.00
-- versus 1000). This keeps recurring routines safe while allowing unit
-- normalization such as 1 litre -> 1000 millilitres.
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
    when 'l' then 'millilitre:' || trim_scale(p_quantity * 1000)::text
    when 'liter' then 'millilitre:' || trim_scale(p_quantity * 1000)::text
    when 'litre' then 'millilitre:' || trim_scale(p_quantity * 1000)::text
    when 'ml' then 'millilitre:' || trim_scale(p_quantity)::text
    when 'milliliter' then 'millilitre:' || trim_scale(p_quantity)::text
    when 'millilitre' then 'millilitre:' || trim_scale(p_quantity)::text
    when 'kg' then 'gram:' || trim_scale(p_quantity * 1000)::text
    when 'kilogram' then 'gram:' || trim_scale(p_quantity * 1000)::text
    when 'g' then 'gram:' || trim_scale(p_quantity)::text
    when 'gram' then 'gram:' || trim_scale(p_quantity)::text
    when 'pc' then 'piece:' || trim_scale(p_quantity)::text
    when 'pcs' then 'piece:' || trim_scale(p_quantity)::text
    else lower(trim(p_unit)) || ':' || trim_scale(p_quantity)::text
  end;
$$;

revoke all on function private.variant_quantity_key(numeric, text)
from public, anon, authenticated;
