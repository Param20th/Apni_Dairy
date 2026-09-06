alter table public.customers
  alter column phone drop not null,
  add column if not exists email text;

update public.customers as customer
set email = lower(auth_user.email)
from auth.users as auth_user
where auth_user.id = customer.id
  and auth_user.email is not null;

create unique index if not exists customers_email_unique_idx
  on public.customers (lower(email))
  where email is not null;

alter table public.customers
  add constraint customers_has_identity
  check (phone is not null or email is not null) not valid;

alter table public.customers validate constraint customers_has_identity;

create or replace function private.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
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
after insert or update of phone, email on auth.users
for each row execute function private.handle_new_auth_user();
