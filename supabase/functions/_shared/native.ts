// Shared helpers for the native-app passkey and account-linking Edge Functions.

import { createClient, type SupabaseClient, type User } from 'jsr:@supabase/supabase-js@2'

// Same relying party as the web app, so passkeys saved in Safari work in the native app.
export const RP_ID = 'thetvbox.github.io'
export const RP_ORIGIN = 'https://thetvbox.github.io'
export const RP_NAME = 'TV Box'

const CHALLENGE_TTL_MS = 5 * 60 * 1000
const MAX_OPEN_LOGIN_CHALLENGES_PER_CLIENT = 10
const MAX_OPEN_LOGIN_CHALLENGES = 5000

export type AppUserRow = { id: string; email: string; username: string; [column: string]: unknown }

export function jsonResponse(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })
}

/** Bypasses RLS; server-side only. */
export function serviceClient(): SupabaseClient {
  return createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
    auth: { persistSession: false, autoRefreshToken: false },
  })
}

/** Throwaway client for exchanging a magic-link token hash for a session without persisting anything. */
export function anonClient(): SupabaseClient {
  return createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!, {
    auth: { persistSession: false, autoRefreshToken: false },
  })
}

/** Serves a function that only answers POST requests. */
export function servePost(handler: (req: Request) => Promise<Response>): void {
  Deno.serve((req) => (req.method === 'POST' ? handler(req) : jsonResponse({ error: 'Method not allowed' }, 405)))
}

export type SignedInMember = { admin: SupabaseClient; authUser: User; user: AppUserRow | null }

/** The caller's login and account, or the 401 to return when the request isn't signed in. */
export async function signedInMember(req: Request, signInError: string): Promise<SignedInMember | Response> {
  const admin = serviceClient()
  const token = bearerToken(req)
  const authUser = await authUserFromToken(admin, token)
  if (!authUser) return jsonResponse({ error: signInError }, 401)
  const user = (await appUserForAuthUser(admin, authUser.id)) ?? (await claimedAccount(admin, token!))
  return { admin, authUser, user }
}

/** An older web account found only by the login's verified email, linked the way the database's own claim does it. */
async function claimedAccount(admin: SupabaseClient, token: string): Promise<AppUserRow | null> {
  const caller = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!, {
    global: { headers: { Authorization: `Bearer ${token}` } },
    auth: { persistSession: false, autoRefreshToken: false },
  })
  const { data: id } = await caller.rpc('claim_account_by_email')
  if (typeof id !== 'string') return null
  const { data } = await admin.from('users').select('*').eq('id', id).maybeSingle()
  return data as AppUserRow | null
}

export async function readJson(req: Request): Promise<Record<string, unknown> | null> {
  try {
    const body = await req.json()
    return body && typeof body === 'object' ? (body as Record<string, unknown>) : null
  } catch {
    return null
  }
}

export function bearerToken(req: Request): string | null {
  const match = /^Bearer\s+(.+)$/i.exec(req.headers.get('authorization') ?? '')
  return match ? match[1].trim() : null
}

export async function authUserFromToken(admin: SupabaseClient, token: string | null): Promise<User | null> {
  if (!token) return null
  const { data, error } = await admin.auth.getUser(token)
  return error ? null : data.user
}

/** Resolves an auth identity to its public.users row via user_auth_links, then the legacy users.auth_user_id. */
export async function appUserForAuthUser(admin: SupabaseClient, authUserId: string): Promise<AppUserRow | null> {
  const { data: link } = await admin
    .from('user_auth_links')
    .select('user_id')
    .eq('auth_user_id', authUserId)
    .maybeSingle()
  const query = admin.from('users').select('*')
  const { data } = link
    ? await query.eq('id', link.user_id).maybeSingle()
    : await query.eq('auth_user_id', authUserId).maybeSingle()
  return data as AppUserRow | null
}

export function isFresh(expiresAt: string, now = Date.now()): boolean {
  return new Date(expiresAt).getTime() >= now
}

/** The caller's address: Cloudflare's own cf-connecting-ip when hosted, else the first forwarded hop on the local stack. */
export function callerAddress(req: Request): string {
  return req.headers.get('cf-connecting-ip')?.trim() || req.headers.get('x-forwarded-for')?.split(',')[0].trim() || 'unknown'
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

export function bytesToBase64Url(bytes: Uint8Array): string {
  let binary = ''
  for (const byte of bytes) binary += String.fromCharCode(byte)
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '')
}

export function base64UrlToBytes(b64url: string): Uint8Array<ArrayBuffer> {
  const padded = b64url.replace(/-/g, '+').replace(/_/g, '/').padEnd(Math.ceil(b64url.length / 4) * 4, '=')
  const binary = atob(padded)
  const bytes = new Uint8Array(binary.length)
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i)
  return bytes
}

export function uuidToBytes(uuid: string): Uint8Array<ArrayBuffer> {
  const hex = uuid.replace(/-/g, '')
  const bytes = new Uint8Array(16)
  for (let i = 0; i < 16; i++) bytes[i] = parseInt(hex.substring(i * 2, i * 2 + 2), 16)
  return bytes
}

/** The account an auth identity is linked to, or null when it is not linked yet. */
export async function linkedUserId(admin: SupabaseClient, authUserId: string): Promise<string | null> {
  const { data } = await admin.from('user_auth_links').select('user_id').eq('auth_user_id', authUserId).maybeSingle()
  return data?.user_id ?? null
}

/** Every login already tied to this account, linked or from before links existed. */
async function loginIds(admin: SupabaseClient, user: AppUserRow): Promise<string[]> {
  const { data: links } = await admin.from('user_auth_links').select('auth_user_id').eq('user_id', user.id)
  const legacyId = typeof user.auth_user_id === 'string' ? [user.auth_user_id] : []
  return [...(links ?? []).map((link) => link.auth_user_id as string), ...legacyId]
}

/** Whether every login on the account uses this email, so a login proving the email may join it; true when it has none. */
export async function loginsShareEmail(admin: SupabaseClient, user: AppUserRow, email: string): Promise<boolean> {
  for (const authId of await loginIds(admin, user)) {
    const { data } = await admin.auth.admin.getUserById(authId)
    if (data.user?.email?.toLowerCase() !== email.toLowerCase()) return false
  }
  return true
}

/** Email of a login already tied to this account, or null when the account has no login yet. */
export async function linkedLoginEmail(admin: SupabaseClient, user: AppUserRow): Promise<string | null> {
  for (const authId of await loginIds(admin, user)) {
    const { data } = await admin.auth.admin.getUserById(authId)
    if (data.user?.email) return data.user.email
  }
  return null
}

/** Links an auth identity to an account. Returns false if it's already linked to a different account. */
export async function linkAuthIdentity(
  admin: SupabaseClient,
  authUserId: string,
  userId: string,
  provider: string,
): Promise<boolean> {
  const existing = await linkedUserId(admin, authUserId)
  if (existing) return existing === userId
  const { error } = await admin.from('user_auth_links').insert({ auth_user_id: authUserId, user_id: userId, provider })
  return !error
}
