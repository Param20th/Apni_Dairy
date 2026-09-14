-- Allow authorized operations staff to record the status transition that is
-- part of admin_update_order. Without this policy, RLS rolls back the entire
-- order update when the function inserts its audit/history row.

drop policy if exists order_history_admin_insert
  on public.order_status_history;

create policy order_history_admin_insert
  on public.order_status_history
  for insert
  to authenticated
  with check (
    changed_by = (select auth.uid())
    and (select private.has_admin_role(
      array['super_admin', 'operations', 'delivery_manager']
    ))
  );
