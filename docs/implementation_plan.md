# Apni Dukaan implementation plan

## Audit snapshot

- Flutter/Material 3 customer app using Riverpod, go_router and Supabase Flutter.
- Supabase project `akkoeieijtccdtzjkcip` is active in `ap-south-1`.
- Email/password authentication is the active implementation, following the
  latest direct product instruction. Phone OTP remains superseded.
- Existing customer routes are guarded and have a designed unknown-route page.
- Products, orders, routines and most secondary routes are placeholders.
- The database contains 12 RLS-enabled tables and no fake catalog/order data.
- Supabase Storage had no buckets before the operational-foundation work.
- There is no admin application, admin authorization model, inventory ledger,
  product media model, or operational analytics layer yet.

## Delivery order

1. Operational backend foundation: admin roles, catalog, variants, inventory,
   stock ledger, suppliers, product sources, image storage and RLS.
2. Admin shell and secure admin login/route guards.
3. Product, category, source and inventory CRUD using live Supabase data.
4. Order, status-history, customer, routine, Mehman and bulk operations.
5. Delivery, refund/replacement, support and payment/credit foundations.
6. Offers, banners, service areas, settings and localized content.
7. Database-backed analytics, security verification and end-to-end QA.

No production seed data will be created. Empty databases must render honest
empty states.
