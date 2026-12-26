// The local stack's clients and logins, shared by every function test.

import { assert } from '@std/assert'
import { createClient, type SupabaseClient } from '@supabase/supabase-js'

export const url = Deno.env.get('SUPABASE_URL') ?? 'http://127.0.0.1:54321'
export const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? ''

function client(key: string): SupabaseClient {
  return createClient(url, key, { auth: { persistSession: false } })
}

/** Reads and writes everything, past the rules members have. */
export const admin = client(Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '')

export const anon = () => client(anonKey)

/** Signs a login in by its email, the way a tapped magic link does. */
export async function sessionToken(email: string): Promise<{ token: string; authUserId: string }> {
  const { data } = await admin.auth.admin.generateLink({ type: 'magiclink', email })
  const { data: verified, error } = await anon().auth.verifyOtp({ token_hash: data.properties!.hashed_token, type: 'magiclink' })
  assert(!error && verified.session, error?.message)
  return { token: verified.session.access_token, authUserId: verified.user!.id }
}

export const ok = () => new Response(null, { status: 200 })
