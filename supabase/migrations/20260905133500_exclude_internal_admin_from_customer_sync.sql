-- The password gate uses a dedicated Auth identity. Keep that technical identity
-- out of the real customer table and its operational counts.

create or replace function private.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce((new.raw_app_meta_data ->> 'internal_admin_gate')::boolean, false) then
    delete from public.customers where id = new.id;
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
after insert or update of phone, email, raw_app_meta_data on auth.users
for each row execute function private.handle_new_auth_user();
