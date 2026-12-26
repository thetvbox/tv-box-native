// The passkey relying party, and the challenges a passkey answers, each good once and for a few minutes.

import type { SupabaseClient } from '@supabase/supabase-js'
import { callerAddress } from './http.ts'

// Same relying party as the web app, so passkeys saved in Safari work in the native app.
export const RP_ID = 'thetvbox.github.io'
export const RP_ORIGIN = 'https://thetvbox.github.io'
export const RP_NAME = 'TV Box'

const CHALLENGE_TTL_MS = 5 * 60 * 1000
const MAX_OPEN_LOGIN_CHALLENGES_PER_CLIENT = 10
const MAX_OPEN_LOGIN_CHALLENGES = 5000

export function isFresh(expiresAt: string, now = Date.now()): boolean {
  return new Date(expiresAt).getTime() >= now
}

/** A keyed hash of the caller's network address, used to count that caller's open sign-in challenges. */
export async function clientKey(req: Request): Promise<string> {
  const address = callerAddress(req)
  const secret = new TextEncoder().encode(Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!)
  const key = await crypto.subtle.importKey('raw', secret, { name: 'HMAC', hash: 'SHA-256' }, false, ['sign'])
  const digest = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(address))
  return Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, '0')).join('')
}

export type LoginChallengeResult = { id: string } | 'limited' | 'failed'

/** Stores a usernameless sign-in challenge, refusing once a caller or everyone together has too many open. */
export async function storeLoginChallenge(admin: SupabaseClient, challenge: string, client: string): Promise<LoginChallengeResult> {
  await admin.from('passkey_login_challenges').delete().lt('expires_at', new Date().toISOString())
  const [mine, all] = await Promise.all([
    admin.from('passkey_login_challenges').select('id', { count: 'exact', head: true }).eq('client_key', client),
    admin.from('passkey_login_challenges').select('id', { count: 'exact', head: true }),
  ])
  if (mine.error || all.error) return 'failed'
  // Without an error, an exact head count always comes back.
  if (mine.count! >= MAX_OPEN_LOGIN_CHALLENGES_PER_CLIENT || all.count! >= MAX_OPEN_LOGIN_CHALLENGES) return 'limited'
  const { data, error } = await admin
    .from('passkey_login_challenges')
    .insert({ challenge, client_key: client, expires_at: new Date(Date.now() + CHALLENGE_TTL_MS).toISOString() })
    .select('id')
    .single()
  return error ? 'failed' : { id: data.id }
}

/** Deleting with a returning select makes the challenge single-use even under concurrent requests. */
export async function consumeLoginChallenge(admin: SupabaseClient, id: string): Promise<string | null> {
  const { data } = await admin
    .from('passkey_login_challenges')
    .delete()
    .eq('id', id)
    .select('challenge, expires_at')
    .maybeSingle()
  return data && isFresh(data.expires_at) ? data.challenge : null
}

export async function storeRegistrationChallenge(admin: SupabaseClient, userId: string, challenge: string): Promise<void> {
  await admin.from('webauthn_challenges').delete().eq('user_id', userId).eq('type', 'registration')
  await admin.from('webauthn_challenges').insert({
    user_id: userId,
    type: 'registration',
    challenge,
    expires_at: new Date(Date.now() + CHALLENGE_TTL_MS).toISOString(),
  })
}

export async function consumeRegistrationChallenge(admin: SupabaseClient, userId: string): Promise<string | null> {
  const { data } = await admin
    .from('webauthn_challenges')
    .delete()
    .eq('user_id', userId)
    .eq('type', 'registration')
    .select('challenge, expires_at')
  const fresh = (data ?? []).find((row) => isFresh(row.expires_at))
  return fresh ? fresh.challenge : null
}
