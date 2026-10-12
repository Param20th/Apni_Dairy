# Apni Dukaan

Hindi-first Flutter MVP for a local dairy and daily-needs store.

## Run

1. Copy `.env.example` to `.env` and add the client-safe Supabase URL and publishable/anon key.
2. Run `flutter pub get`.
3. Run `flutter run`. Local development loads `.env` automatically.

In VS Code, select **Apni Dairy Web — Chrome** or **Apni Dairy Web — Edge** from Run and Debug. Build-time
`--dart-define` values still override `.env` for CI and production builds.

For local browser debugging with the installed Flutter 3.47.1 SDK, use:

```powershell
flutter run -d chrome --no-web-experimental-hot-reload
flutter run -d edge --no-web-experimental-hot-reload
```

Run one command at a time. The default web hot-reload runtime failed to complete
debug attachment on this machine. The compatibility flag uses the older module
loader and supports debugging and hot restart (`R`), but not state-preserving hot
reload. Flutter marks this flag deprecated; recheck the default mode after an SDK
upgrade before removing it. Both VS Code profiles include this flag.

Wait for `Debug service listening on ...` and `A Dart VM Service ...` to confirm
attachment. The command menu and completion of the compilation timer alone do
not confirm a debugger connection. Use `q` in the running terminal to stop the app.

Without credentials, the app opens a friendly configuration screen instead of crashing. Never place a Supabase `service_role` key or payment secret in Flutter.

## Admin Control Center

The password-gated dashboard is available at `/#/admin` on Flutter web. The
password is verified by the `admin-login` Supabase Edge Function and is never
included in Dart, `.env`, HTML, assets, local storage, or migration files.

Before enabling the gate in a hosted environment:

1. Apply the migrations in `supabase/migrations`.
2. Review and deploy `supabase/functions/admin-login` with JWT verification
   disabled because the function performs its own password authentication.
3. Add `ADMIN_GATE_PASSWORD` under **Supabase Dashboard → Edge Functions →
   Secrets**. Enter the private value there; do not add it to this repository.

Successful verification creates a temporary six-hour Supabase admin session.
Row-level security independently checks that expiry on every protected query,
and dashboard logout clears the persisted Supabase session.

The first Step 2 slice provides live operational totals and today's scheduled
preparation demand. Orders, schedules, products, inventory, customers, and
settings management are now available behind the same role model. See
[docs/admin_control_center.md](docs/admin_control_center.md) for controls,
verification and deployment steps.

Link a Supabase project and apply the SQL files in `supabase/migrations` in timestamp order. Email/password authentication is handled by Supabase Auth; hosted projects require email confirmation by default.

See [docs/foundation.md](docs/foundation.md) for the Step 1 architecture.

## Web deployment

Always deploy the generated `build/web` directory, not the repository root and
not the source `web` directory:

```powershell
powershell -File tool/build_web.ps1
```

The release script validates that `.env` contains only the Supabase URL and a
client-safe publishable/anon key, passes them as Dart build-time defines, and
checks that the generated JavaScript contains both values. Never build a hosted
release with the plain `flutter build web` command: the copied `.env` asset is
excluded from GitHub, and Vercel serves the checked-in `build/web` output without
recompiling Dart. Vercel dashboard environment variables cannot modify an already
compiled Flutter bundle. Rebuild with this script before committing a release.

The repository includes SPA fallbacks for Vercel, Netlify/Cloudflare Pages,
Firebase Hosting, and hosts that use `404.html`. Static files are served first;
unknown paths fall back to `index.html` so Flutter can handle the route. The
admin URL remains `/#/admin`; `/admin` is also protected from a hosting-level
404 on providers that apply the included rewrite configuration.

When hosting below a subdirectory instead of a domain root, rebuild with the
matching path, for example `--base-href /apni-dukaan/`. A root deployment must
use the default `/` base href.
