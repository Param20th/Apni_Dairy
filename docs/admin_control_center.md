# Admin Control Center

Open `/#/admin`, enter the server-managed dashboard password, and use the left navigation (drawer on mobile).

## Available controls

- Overview: live order, revenue, subscription, customer and inventory totals.
- Orders: live updates, search/status filters, details, fulfilment status, cancellation and payment confirmation.
- Products/Categories: create, edit, duplicate, archive/restore, delete where safe, add variants and upload a primary image.
- Inventory: atomic stock changes with a required reason and immutable movement/audit history.
- Delivery Schedules: pause/resume/cancel, edit future quantity/time, skip a date or override one date.
- Customers: view operational totals, contact, pause or block with a recorded reason.
- Offers/Content/Appearance: timed offers and pop-ups, bilingual content blocks and validated design tokens.
- Payments/Areas/Notifications: manual payment states, postal-code delivery rules, delivery slots and in-app notifications.
- Activity Log: read-only admin audit history.

Product and inventory changes are read from Supabase by the customer app. Content keys currently rendered on Home are `announcement_bar`, `homepage_heading`, and `service_description`. Appearance is stored under the `appearance` setting.

## Local run

```powershell
flutter pub get
flutter run -d chrome --no-web-experimental-hot-reload
```

## Verification

```powershell
flutter analyze
flutter test
flutter build web --release
```

## Deployment

1. Apply every SQL file in `supabase/migrations` in timestamp order to the target Supabase project.
2. Deploy `supabase/functions/admin-login` with JWT verification disabled; it performs its own rate-limited server-side password verification.
3. Configure the `ADMIN_GATE_PASSWORD` Edge Function secret.
4. Build Flutter web with client-safe `SUPABASE_URL` and `SUPABASE_ANON_KEY` values.
5. Publish `build/web` with the existing hosting provider and verify `/#/admin` plus a customer checkout.

SMS, WhatsApp message delivery, online-payment verification and refunds require external provider credentials. The dashboard does not claim those actions succeeded when no provider exists.
