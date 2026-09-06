-- Expiring server-issued sessions for the password-gated admin control center.
-- The admin password itself is an Edge Function secret and is never stored here.

alter table public.admin_users
  add column if not exists session_valid_until timestamptz;

create table if not exists public.admin_login_attempts (
  fingerprint_hash text primary key check (fingerprint_hash ~ '^[0-9a-f]{64}$'),
  failed_attempts integer not null default 0 check (failed_attempts >= 0),
  blocked_until timestamptz,
  updated_at timestamptz not null default now()
);

alter table public.admin_login_attempts enable row level security;
revoke all on public.admin_login_attempts from public, anon, authenticated;

create or replace function private.has_admin_role(required_roles text[] default null)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select (select auth.uid()) is not null and exists (
    select 1
    from public.admin_users
    where user_id = (select auth.uid())
      and active
      and session_valid_until > now()
      and (required_roles is null or role = any(required_roles))
  );
$$;

revoke all on function private.has_admin_role(text[]) from public, anon, authenticated;
grant usage on schema private to authenticated;
grant execute on function private.has_admin_role(text[]) to authenticated;

drop policy if exists admin_users_authorized_read on public.admin_users;
create policy admin_users_authorized_read on public.admin_users
  for select to authenticated
  using (
    (
      user_id = (select auth.uid())
      and active
      and session_valid_until > now()
    )
    or (select private.has_admin_role(array['super_admin']))
  );

comment on column public.admin_users.session_valid_until is
  'Server-controlled expiry for a temporary admin dashboard session.';
comment on table public.admin_login_attempts is
  'Server-only rate-limit state for the admin password gate; contains no raw IP addresses.';
