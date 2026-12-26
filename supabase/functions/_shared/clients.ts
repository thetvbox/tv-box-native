// Supabase clients that never keep a session.

import { createClient, type SupabaseClient } from '@supabase/supabase-js'

function client(key: string, headers: Record<string, string> = {}): SupabaseClient {
  return createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get(key)!, {
    global: { headers },
    auth: { persistSession: false, autoRefreshToken: false },
  })
}

/** Bypasses RLS; server-side only. */
export function serviceClient(): SupabaseClient {
  return client('SUPABASE_SERVICE_ROLE_KEY')
}

/** Throwaway client for exchanging a magic-link token hash for a session. */
export function anonClient(): SupabaseClient {
  return client('SUPABASE_ANON_KEY')
}

/** Reads and writes as the member whose session the token is. */
export function memberClient(token: string): SupabaseClient {
  return client('SUPABASE_ANON_KEY', { Authorization: `Bearer ${token}` })
}
