-- The schedule save RPC operates entirely through owner-scoped RLS policies;
-- it does not need elevated table privileges.
alter function public.save_customer_routine(uuid, uuid, uuid, uuid, numeric, smallint[], text, date, date)
security invoker;
