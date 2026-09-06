-- Make the server-only intent explicit to database advisors as well as grants.
create policy admin_login_attempts_server_only
  on public.admin_login_attempts
  for all
  to public
  using (false)
  with check (false);
