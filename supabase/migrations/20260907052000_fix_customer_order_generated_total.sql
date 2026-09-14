-- The orders.total column is generated from subtotal + delivery_fee. The
-- checkout RPC must therefore leave it to PostgreSQL instead of inserting it.

do $$
declare
  function_ddl text;
begin
  select pg_get_functiondef(
    'public.create_customer_order(jsonb,uuid,date,text,text,text,text,uuid,text)'::regprocedure
  ) into function_ddl;

  function_ddl := replace(
    function_ddl,
    'subtotal,delivery_fee,total,customer_note',
    'subtotal,delivery_fee,customer_note'
  );
  function_ddl := replace(
    function_ddl,
    'subtotal_value,fee_value,subtotal_value+fee_value-discount_value,p_customer_note',
    'subtotal_value-discount_value,fee_value,p_customer_note'
  );

  if position('delivery_fee,total,customer_note' in function_ddl) > 0 then
    raise exception 'checkout function total-column rewrite did not apply';
  end if;

  execute function_ddl;
end;
$$;
