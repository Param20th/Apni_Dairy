-- orders.total is generated from subtotal + delivery_fee. The recurring
-- generator must not insert an explicit value into that generated column.
do $migration$
declare
  v_definition text;
  v_columns_fragment text := 'subtotal, delivery_fee, total';
  v_values_fragment text := 'variant_row.selling_price * v_delivery_quantity,' || chr(10) ||
    '      area_row.delivery_charge,' || chr(10) ||
    '      variant_row.selling_price * v_delivery_quantity + area_row.delivery_charge';
begin
  select pg_get_functiondef('private.generate_routine_orders(date)'::regprocedure)
  into v_definition;

  if position(v_columns_fragment in v_definition) = 0
     or position(v_values_fragment in v_definition) = 0 then
    raise exception 'Unexpected generate_routine_orders definition; refusing unsafe rewrite';
  end if;

  v_definition := replace(
    v_definition,
    v_columns_fragment,
    'subtotal, delivery_fee'
  );
  v_definition := replace(
    v_definition,
    v_values_fragment,
    'variant_row.selling_price * v_delivery_quantity,' || chr(10) ||
    '      area_row.delivery_charge'
  );

  execute v_definition;
end
$migration$;

revoke all on function private.generate_routine_orders(date)
from public, anon, authenticated;
