# Apni Dairy — Step 1 Foundation

## Product boundary

This phase establishes information architecture, safe navigation, design tokens, service contracts, authentication boundaries, data ownership, and reusable states. The final homepage, real product imagery, Rive artwork, payment execution, order workflows, and admin console remain later work.

The governing experience is **देखो → सुनो → चुनो → मंगाओ**. Hindi is the default locale, critical actions use familiar language, and no operation is declared successful before Supabase confirms it.

## Information architecture and journeys

- Entry: splash → short onboarding → mobile OTP → basic profile/address (next feature phase) → home.
- One-time order: home → products/pictures/audio → product → summary → checkout → backend confirmation → status.
- Routine: home → रोज़ का दूध → quantity → morning/evening → days → payment plan → visual/audio confirmation → backend activation.
- Temporary change: active routine → tomorrow/pause → `routine_override`; never edit the permanent routine.
- Mehman: home → quick extra products → real delivery window → confirmation/payment.
- Bulk: home → reason → WhatsApp/call; never normal checkout.
- Trust: product/home → source story using only real dairy data.

Bottom navigation is limited to घर, सामान, मेरा दूध, मदद. Profile and orders are secondary.

## Route map

| Route | Auth | Purpose |
|---|---:|---|
| `/splash` | No | Non-blank startup and boot decision |
| `/configuration` | No | Graceful missing/failed Supabase setup |
| `/onboarding`, `/login`, `/otp` | No | Welcome and phone OTP |
| `/home` | Yes | Step 1 navigation preview |
| `/products`, `/products/:productId` | Yes | Catalog/detail foundations |
| `/cart`, `/checkout`, `/orders` | Yes | One-time order foundations |
| `/recurring-milk` | Yes | Routine/override foundation |
| `/mehman`, `/bulk-order` | Yes | Signature quick paths |
| `/source-story`, `/profile`, `/voice`, `/help` | Yes | Supporting flows |

Unknown routes render a Hindi recovery screen. Guards send protected pages to mobile login, avoid auth loops, and isolate missing configuration.

## UI and design system

```text
Onboarding          Login               Authenticated shell
[Guide + Namaste]   [Back]              [Hindi heading]
[Hindi headline]    [Mobile label]      [Guide/content]
[Short explanation] [+91 input]         [Large cards/actions]
[Large CTA]         [Large OTP CTA]      [4-item bottom nav]
```

The palette is primary `#1F7A4D`, background `#FFFDF7`, supporting card `#DDF4E7`, special-only orange `#F59E42`, text `#1F2933`, and muted text `#667085`. Hindi uses Noto Sans Devanagari with system fallbacks. Layout uses safe areas, 720dp readable width, adaptive 16/32dp gutters, 4/8dp rhythm, 48dp controls, Material icons, and no structural emoji. Motion is short, purposeful, and never task-blocking.

Reusable primitives include responsive pages, action/product cards, voice controls, loading/empty/error states, bottom navigation, and an animated-guide placeholder. `MascotController` is the only future animation-state entry point.

## Flutter architecture

```text
lib/
  app/                 app root
  core/config/         compile-time environment
  core/constants/      shared policy values
  core/routing/        go_router graph and guards
  core/theme/          palette/type/spacing/radius/shadows/motion
  core/utils/          phone normalization
  core/widgets/        reusable accessible UI
  features/*/          presentation/application/data boundaries
  mascot/              central state/controller/widget
  services/supabase/   resilient bootstrap
  services/storage/    secure identity hints
  services/voice/      replaceable STT/TTS adapters
  l10n/                Hindi/English ARB files
```

Riverpod owns app/session/feature state. Widgets do not own backend rules. SharedPreferences is reserved for non-sensitive drafts/settings; secure storage holds identity hints. Supabase owns auth-session persistence and refresh.

## Authentication and identity

`PhoneNumber.tryParseIndian` normalizes common input to E.164 `+91XXXXXXXXXX`; invalid/non-Indian numbers fail locally. Supabase Phone Auth sends and verifies SMS OTP; email/password is absent. After OTP, `AuthRepository` idempotently upserts `customers` using `auth.users.id`. Constraints enforce one profile per auth user and globally unique normalized phone. RLS requires `auth.uid() = customers.id`.

## Database, routines, and payments

The migration defines customers, addresses, dairies, products, routines, routine overrides, orders/items, deliveries, monthly accounts, payments, and bulk enquiries. Every exposed table has RLS. Customers see only owned data, plus active products and verified dairies. Admin writes stay closed until explicit app roles are designed.

Routine resolution: active routine → weekday → unique `(routine_id,date)` override → skip/override quantity → otherwise permanent quantity. Payment plan (`per_delivery`, `monthly`, `prepaid`) is separate from method (`upi`, `cash`). Payment verification belongs in an Edge Function; Flutter never contains secrets.

## Voice, mascot, offline, analytics

Voice pipeline: replaceable STT → normalized transcript → deterministic parser → catalog validation → visual/audio draft → explicit confirmation → backend. AI cannot invent products, prices, stock, source, or windows. TTS prevents overlap and defaults to Hindi. Planned mascot states cover idle, welcome, listening, thinking, speaking, pointing, success, pause/error, payment, delivery, and bulk.

Offline storage is only for cart/routine drafts, locale, and non-sensitive UI state. It never claims order success. Analytics will use the Master Prompt event vocabulary and never retain microphone audio.

## Testing strategy

- Unit: phone normalization, routine overrides, voice parsing, repositories.
- Widget: missing-config startup, login validation, unknown route, compact widths, text scaling.
- Integration: OTP/profile idempotency, RLS ownership, order transaction, payment callback.
- Device: budget Android, weak network, Hindi TTS/STT/Hinglish, TalkBack, landscape, large text, Rive performance.

Step 2 should build the custom homepage reference without altering route names, palette tokens, authentication, or data ownership.
