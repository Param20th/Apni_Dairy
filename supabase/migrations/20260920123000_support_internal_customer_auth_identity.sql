-- Customer PIN users authenticate through an opaque internal Auth email because
-- native Supabase phone Auth is disabled unless an SMS provider is configured.
-- The customer-facing identity remains the normalized phone number only.

create or replace function private.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_customer_phone text;
begin
  if coalesce((new.raw_app_meta_data ->> 'internal_admin_gate')::boolean, false) then
    delete from public.customers where id = new.id;
    return new;
  end if;

  if coalesce((new.raw_app_meta_data ->> 'customer_pin_auth')::boolean, false) then
    v_customer_phone := new.raw_user_meta_data ->> 'customer_phone';
    if v_customer_phone !~ '^\+91[6-9][0-9]{9}$' then
      v_customer_phone := null;
    end if;

    insert into public.customers (id, phone, email)
    values (new.id, v_customer_phone, null)
    on conflict (id) do update
      set phone = coalesce(excluded.phone, public.customers.phone),
          email = null,
          updated_at = now();
    return new;
  end if;

  if new.phone is not null or new.email is not null then
    insert into public.customers (id, phone, email)
    values (new.id, new.phone, lower(new.email))
    on conflict (id) do update
      set phone = excluded.phone,
          email = excluded.email,
          updated_at = now();
  end if;
  return new;
end;
$$;

revoke all on function private.handle_new_auth_user()
  from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert or update of phone, email, raw_app_meta_data, raw_user_meta_data
on auth.users
for each row execute function private.handle_new_auth_user();
