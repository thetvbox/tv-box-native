-- Lets passkey-login-options count open sign-in challenges per caller.
alter table public.passkey_login_challenges add column if not exists client_key text;
create index if not exists passkey_login_challenges_client_key_idx on public.passkey_login_challenges (client_key);
