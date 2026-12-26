// Which account a login belongs to, and joining a login to one.

import type { SupabaseClient, User } from '@supabase/supabase-js'
import { memberClient, serviceClient } from './clients.ts'
import { bearerToken, jsonResponse } from './http.ts'

export type AppUserRow = { id: string; email: string; username: string; [column: string]: unknown }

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
  const { data: id, error } = await memberClient(token).rpc('claim_account_by_email')
  if (error) throw error
  return typeof id === 'string' ? await accountWhere(admin, 'id', id) : null
}

/** One account by a column, or null when there's none; a read that fails is thrown, never taken for no account. */
async function accountWhere(admin: SupabaseClient, column: 'id' | 'auth_user_id', value: string): Promise<AppUserRow | null> {
  const { data, error } = await admin.from('users').select('*').eq(column, value).maybeSingle()
  if (error) throw error
  return data as AppUserRow | null
}

/** The account whose own email this is, whatever its case; emails are kept where only the server can read them. */
export async function accountForEmail(admin: SupabaseClient, email: string): Promise<AppUserRow | null> {
  const { data: id, error } = await admin.rpc('account_for_email', { p_email: email })
  if (error) throw error
  return typeof id === 'string' ? await accountWhere(admin, 'id', id) : null
}

/** The email an account was made with, or null when it was made without one. */
export async function emailForAccount(admin: SupabaseClient, userId: string): Promise<string | null> {
  const { data, error } = await admin.rpc('email_for_account', { p_user_id: userId })
  if (error) throw error
  return typeof data === 'string' ? data : null
}

export async function authUserFromToken(admin: SupabaseClient, token: string | null): Promise<User | null> {
  if (!token) return null
  const { data, error } = await admin.auth.getUser(token)
  return error ? null : data.user
}

/** Resolves an auth identity to its public.users row via user_auth_links, then the legacy users.auth_user_id. */
export async function appUserForAuthUser(admin: SupabaseClient, authUserId: string): Promise<AppUserRow | null> {
  const linked = await linkedUserId(admin, authUserId)
  return linked ? await accountWhere(admin, 'id', linked) : await accountWhere(admin, 'auth_user_id', authUserId)
}

/** The account an auth identity is linked to, or null when it is not linked yet. */
export async function linkedUserId(admin: SupabaseClient, authUserId: string): Promise<string | null> {
  const { data } = await admin.from('user_auth_links').select('user_id').eq('auth_user_id', authUserId).maybeSingle()
  return data?.user_id ?? null
}

/** Every login already tied to this account, linked or from before links existed. */
export async function loginIds(admin: SupabaseClient, user: AppUserRow): Promise<string[]> {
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
