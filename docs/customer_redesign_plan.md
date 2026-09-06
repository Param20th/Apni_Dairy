# Customer redesign implementation plan

## Audit snapshot

- Feature-based Flutter structure, Riverpod state, `go_router`, and Supabase repositories are already in place.
- Email/password is the current authentication contract; phone OTP instructions are superseded.
- Catalog, product details, cart state, orders, and profile have functional first slices.
- Checkout, recurring milk, guest milk, source story, voice UI, help, and bulk order still use foundation placeholders.
- The approved green, milk-white, light-green, orange, dark-text, and muted-text palette is preserved.
- The original app had Hindi/English ARBs but a hardcoded Hindi locale, five bottom tabs including Cart, static home actions, spinner-only loading, and no Rive asset.
- Product and financial data must remain backend-driven; empty databases must not display invented values.

## Delivery phases

1. Foundation: exact design tokens, persistent Hindi/English/Punjabi/Urdu selection, RTL, reusable household UI components, and a Rive-compatible character state contract.
2. Signature home: contextual command area, रोज़मर्रा actions, conditional cart tray, live categories/recent products, and voice confirmation flow.
3. Household flows: recurring milk, one-day guest increase, reorder, and backend-driven monthly account.
4. Commerce completion: explore polish, cart quantities, staged checkout, order success, and status tracking.
5. Quality: localized copy removal from remaining hardcoded screens, skeletons, reduced motion, large-text QA, 360/390/430dp tests, and release builds.

## Current slice

The first foundation slice and contextual home shell are implemented. Backend-dependent routine, reorder, address, and balance values intentionally remain setup/navigation states until their repositories are connected.
