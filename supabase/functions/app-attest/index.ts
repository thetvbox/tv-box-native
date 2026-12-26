// Records that a sign-in comes from the real TV Box on a real Apple device, which making an account can then require.

import { authUserFromToken } from '../_shared/accounts.ts'
import { isGenuineApp } from '../_shared/genuine_app.ts'
import { bytesToBase64Url, sha256 } from '../_shared/bytes.ts'
import { serviceClient } from '../_shared/clients.ts'
import { bearerToken, jsonResponse, readJson, servePost } from '../_shared/http.ts'

const CHECKS_PER_DAY = 20
const CHALLENGE_BYTES = 32
const NOT_CONFIRMED = "We couldn't confirm this is TV Box. Try again."

servePost(async (req) => {
  const admin = serviceClient()
  const login = await authUserFromToken(admin, bearerToken(req))
  if (!login) return jsonResponse({ error: 'Sign in first.' }, 401)
  const body = await readJson(req)

  if (body?.action === 'start') {
    const { data: known, error } = await admin.from('app_checks').select('auth_user_id').eq('auth_user_id', login.id).maybeSingle()
    if (error) throw error
    if (known) return jsonResponse({ confirmed: true }, 200)
    const { data: allowed } = await admin.rpc('spend_attempt', { p_kind: 'app-check', p_key: login.id, p_limit: CHECKS_PER_DAY })
    if (allowed !== true) return jsonResponse({ error: 'Too many tries today. Try again tomorrow.' }, 429)
    const challenge = bytesToBase64Url(crypto.getRandomValues(new Uint8Array(CHALLENGE_BYTES)))
    const { error: unsaved } = await admin.rpc('start_app_check', { p_login: login.id, p_challenge: challenge })
    if (unsaved) throw unsaved
    return jsonResponse({ confirmed: false, challenge }, 200)
  }

  if (body?.action !== 'finish' || typeof body.key_id !== 'string' || typeof body.statement !== 'string') {
    return jsonResponse({ error: 'action must be start, or finish with a key_id and a statement' }, 400)
  }
  const { data: challenge, error } = await admin.rpc('take_app_check', { p_login: login.id })
  if (error) throw error
  if (typeof challenge !== 'string') return jsonResponse({ error: NOT_CONFIRMED }, 400)
  const hash = await sha256(new TextEncoder().encode(challenge))
  if (!(await isGenuineApp(body.statement, body.key_id, hash))) return jsonResponse({ error: NOT_CONFIRMED }, 403)
  // A key counts for one sign-in only, so a statement can't be passed around.
  const { error: refused } = await admin.from('app_checks').insert({ auth_user_id: login.id, key_id: body.key_id })
  if (refused) {
    console.error('An app check could not be kept', refused.message)
    return jsonResponse({ error: NOT_CONFIRMED }, 409)
  }
  return jsonResponse({ confirmed: true }, 200)
})
