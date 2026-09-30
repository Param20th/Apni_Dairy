alter table public.dairies
  add column if not exists email text;

alter table public.dairies
  drop constraint if exists dairies_email_format;

alter table public.dairies
  add constraint dairies_email_format
  check (email is null or email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$');

update public.dairies
set
  phone = '+91 94116 39067',
  whatsapp_number = '919411639067',
  email = 'apnidukaan605@gmail.com',
  updated_at = now()
where active = true;
