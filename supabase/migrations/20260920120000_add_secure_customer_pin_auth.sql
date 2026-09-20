-- Secure server-only credentials for the customer mobile-number + PIN flow.
-- The Edge Functions HMAC the normalized phone/PIN with a server-held secret
-- before this layer applies bcrypt. Raw PIN values never reach PostgreSQL.

create table if not exists private.customer_pin_credentials (
  user_id uuid primary key references auth.users(id) on delete cascade,
  phone_hash text not null unique check (phone_hash ~ '^[0-9a-f]{64}$'),
  pin_hash text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists private.customer_pin_attempts (
  phone_hash text primary key check (phone_hash ~ '^[0-9a-f]{64}$'),
  failed_attempts smallint not null default 0 check (failed_attempts between 0 and 5),
  blocked_until timestamptz,
  last_attempt_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists customer_pin_attempts_blocked_until_idx
  on private.customer_pin_attempts (blocked_until)
  where blocked_until is not null;

revoke all on private.customer_pin_credentials from public, anon, authenticated;
revoke all on private.customer_pin_attempts from public, anon, authenticated;

create or replace function public.register_customer_pin(
  p_user_id uuid,
  p_phone_hash text,
  p_pin_proof text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_phone_hash !~ '^[0-9a-f]{64}$' or p_pin_proof !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid credential material' using errcode = '22023';
  end if;

  if not exists (
    select 1
    from auth.users u
    join public.customers c on c.id = u.id
    where u.id = p_user_id
      and encode(extensions.digest(c.phone, 'sha256'), 'hex') = p_phone_hash
      and not coalesce((u.raw_app_meta_data ->> 'internal_admin_gate')::boolean, false)
  ) then
    raise exception 'customer identity mismatch' using errcode = '42501';
  end if;

  insert into private.customer_pin_credentials (user_id, phone_hash, pin_hash)
  values (
    p_user_id,
    p_phone_hash,
    extensions.crypt(p_pin_proof, extensions.gen_salt('bf', 12))
  )
  on conflict do nothing;

  return found;
end;
$$;

create or replace function public.verify_customer_pin(
  p_phone_hash text,
  p_pin_proof text
)
returns table (result text, matched_user_id uuid)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_attempt private.customer_pin_attempts%rowtype;
  v_stored_hash text;
  v_user_id uuid;
  v_failures smallint;
  v_now timestamptz := clock_timestamp();
  v_dummy_hash text := '$2a$12$KIXxO1n7BMhVGzkz68TJxuVIqbkDIlHwHw0QrtMFMv3x5C6VvJ7nK';
begin
  if p_phone_hash !~ '^[0-9a-f]{64}$' or p_pin_proof !~ '^[0-9a-f]{64}$' then
    return query select 'invalid'::text, null::uuid;
    return;
  end if;

  insert into private.customer_pin_attempts (phone_hash, failed_attempts, last_attempt_at, updated_at)
  values (p_phone_hash, 0, v_now - interval '2 seconds', v_now)
  on conflict (phone_hash) do nothing;

  select * into v_attempt
  from private.customer_pin_attempts
  where phone_hash = p_phone_hash
  for update;

  if v_attempt.blocked_until is not null and v_attempt.blocked_until > v_now then
    return query select 'locked'::text, null::uuid;
    return;
  end if;

  if v_attempt.last_attempt_at > v_now - interval '1 second' then
    return query select 'throttled'::text, null::uuid;
    return;
  end if;

  if v_attempt.blocked_until is not null then
    update private.customer_pin_attempts
    set failed_attempts = 0, blocked_until = null, updated_at = v_now
    where phone_hash = p_phone_hash;
    v_attempt.failed_attempts := 0;
  end if;

  select credentials.user_id, credentials.pin_hash
  into v_user_id, v_stored_hash
  from private.customer_pin_credentials credentials
  where credentials.phone_hash = p_phone_hash;

  if extensions.crypt(p_pin_proof, coalesce(v_stored_hash, v_dummy_hash)) =
      coalesce(v_stored_hash, v_dummy_hash)
      and v_user_id is not null then
    delete from private.customer_pin_attempts where phone_hash = p_phone_hash;
    return query select 'ok'::text, v_user_id;
    return;
  end if;

  v_failures := least(5, v_attempt.failed_attempts + 1);
  update private.customer_pin_attempts
  set failed_attempts = v_failures,
      blocked_until = case when v_failures >= 5 then v_now + interval '15 minutes' else null end,
      last_attempt_at = v_now,
      updated_at = v_now
  where phone_hash = p_phone_hash;

  return query
    select case when v_failures >= 5 then 'locked' else 'invalid' end::text,
           null::uuid;
end;
$$;

create or replace function public.replace_customer_pin(
  p_user_id uuid,
  p_new_pin_proof text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_new_pin_proof !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid credential material' using errcode = '22023';
  end if;

  update private.customer_pin_credentials
  set pin_hash = extensions.crypt(p_new_pin_proof, extensions.gen_salt('bf', 12)),
      updated_at = now()
  where user_id = p_user_id;
  return found;
end;
$$;

create or replace function public.customer_pin_is_enrolled(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from private.customer_pin_credentials where user_id = p_user_id
  );
$$;

revoke all on function public.register_customer_pin(uuid, text, text) from public, anon, authenticated;
revoke all on function public.verify_customer_pin(text, text) from public, anon, authenticated;
revoke all on function public.replace_customer_pin(uuid, text) from public, anon, authenticated;
revoke all on function public.customer_pin_is_enrolled(uuid) from public, anon, authenticated;

grant execute on function public.register_customer_pin(uuid, text, text) to service_role;
grant execute on function public.verify_customer_pin(text, text) to service_role;
grant execute on function public.replace_customer_pin(uuid, text) to service_role;
grant execute on function public.customer_pin_is_enrolled(uuid) to service_role;

comment on table private.customer_pin_credentials is
  'Server-only bcrypt hashes of HMAC-derived customer PIN proofs; never stores a raw PIN.';
comment on table private.customer_pin_attempts is
  'Server-only customer PIN login throttling and 15-minute lockout state.';
