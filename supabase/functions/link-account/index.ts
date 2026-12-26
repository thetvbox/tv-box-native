// Attaches the signed-in identity (e.g. an Apple private-relay login) to the account proven by a second, verified identity.

import {
  appUserForAuthUser,
  authUserFromToken,
  linkAuthIdentity,
  linkedUserId,
  loginsShareEmail,
} from '../_shared/accounts.ts'
import { serviceClient } from '../_shared/clients.ts'
import { bearerToken, jsonResponse, readJson, servePost } from '../_shared/http.ts'

servePost(async (req) => {
  const body = await readJson(req)
  const secondaryToken = body?.secondary_access_token
  if (typeof secondaryToken !== 'string' || !secondaryToken) {
    return jsonResponse({ error: 'secondary_access_token is required' }, 400)
  }

  const admin = serviceClient()
  const primary = await authUserFromToken(admin, bearerToken(req))
  const secondary = await authUserFromToken(admin, secondaryToken)
  if (!primary || !secondary) return jsonResponse({ error: 'Sign in again to link your account.' }, 401)
  if (primary.id === secondary.id) return jsonResponse({ error: 'Those are the same sign-in.' }, 400)

  let target = await appUserForAuthUser(admin, secondary.id)
  if (!target && secondary.email && secondary.email_confirmed_at) {
    // Accounts made on the web before emails were lowercased keep their original case, so match the way the unique index does.
    const pattern = secondary.email.replace(/[\\%_]/g, (character) => `\\${character}`)
    const { data } = await admin.from('users').select('*').ilike('email', pattern).maybeSingle()
    // As the database's own claim does: an email match joins an account only if its logins all use that email too.
    if (data && !(await loginsShareEmail(admin, data, secondary.email))) {
      return jsonResponse({ error: 'That email belongs to an account another sign-in already uses.' }, 409)
    }
    target = data
  }
  if (!target) return jsonResponse({ error: 'No account found for that email.' }, 404)

  const secondaryProvider = secondary.app_metadata?.provider ?? 'email'
  const primaryProvider = primary.app_metadata?.provider ?? 'unknown'
  const existingLinks = await Promise.all([secondary.id, primary.id].map((id) => linkedUserId(admin, id)))
  if (existingLinks.some((userId) => userId && userId !== target.id)) {
    return jsonResponse({ error: 'This sign-in is already linked to a different account.' }, 409)
  }
  const linked =
    (await linkAuthIdentity(admin, secondary.id, target.id, secondaryProvider)) &&
    (await linkAuthIdentity(admin, primary.id, target.id, primaryProvider))
  if (!linked) return jsonResponse({ error: 'Could not link this sign-in. Try again.' }, 500)

  return jsonResponse({ user: target }, 200)
})
