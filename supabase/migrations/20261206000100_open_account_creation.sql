-- New accounts no longer need an invite code: signing in with Apple, a passkey, or an emailed code is the way in, and the
-- 18+ age check, the Terms, reports, and blocks keep members safe. redeem_invite stays until the website stops asking.
drop trigger if exists trg_require_invite_for_new_account on public.users;
drop function if exists public.require_invite_for_new_account();
