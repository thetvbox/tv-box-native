-- New accounts no longer need an invite code: signing in with Apple, a passkey, or an emailed code is the way in, and the
-- 18+ age check, the Terms, reports, and blocks keep members safe. Everything the invite code used goes with it.
drop trigger if exists trg_require_invite_for_new_account on public.users;
drop function if exists public.require_invite_for_new_account();
drop function if exists public.redeem_invite(text);
drop function if exists private.redeem_invite(text);
drop function if exists private.has_redeemed_invite();
drop table if exists public.invite_attempts;
drop table if exists public.invite_redemptions;
delete from vault.secrets where name = 'invite_code';
