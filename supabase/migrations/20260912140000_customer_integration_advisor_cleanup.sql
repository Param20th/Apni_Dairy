-- Cover new foreign-key access paths and remove the overlapping notification
-- SELECT policy reported by the database advisor.
create index if not exists order_email_events_order_idx
on private.order_email_events(order_id);

create index if not exists monthly_account_entries_account_idx
on public.monthly_account_entries(account_id, created_at desc);

create index if not exists monthly_account_entries_customer_idx
on public.monthly_account_entries(customer_id, created_at desc);

create index if not exists notification_reads_customer_idx
on public.notification_reads(customer_id, read_at desc);

drop policy if exists notifications_admin_all on public.notifications;
create policy notifications_admin_insert
on public.notifications for insert to authenticated
with check ((select private.has_admin_role(array['super_admin','operations','customer_support'])));
create policy notifications_admin_update
on public.notifications for update to authenticated
using ((select private.has_admin_role(array['super_admin','operations','customer_support'])))
with check ((select private.has_admin_role(array['super_admin','operations','customer_support'])));
create policy notifications_admin_delete
on public.notifications for delete to authenticated
using ((select private.has_admin_role(array['super_admin','operations','customer_support'])));
