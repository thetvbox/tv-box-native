// Deletes the signed-in member's account for good: their row in public.users (every table that belongs to them cascades
// from it) and every login tied to it, so the web app and the iOS app both lose it at once.

import { appUserForAuthUser, authUserFromToken, bearerToken, jsonResponse, readJson, serviceClient } from '../_shared/native.ts'

const DELETE_CONFIRMATION = 'DELETE'

Deno.serve(async (req) => {
  if (req.method !== 'POST') return jsonResponse({ error: 'Method not allowed' }, 405)

  const admin = serviceClient()
  const authUser = await authUserFromToken(admin, bearerToken(req))
  if (!authUser) return jsonResponse({ error: 'Sign in to delete your account.' }, 401)

  // The app sends the confirmation only after the member confirms, so a stray call can't delete anything.
  const body = await readJson(req)
  if (body?.confirm !== DELETE_CONFIRMATION) return jsonResponse({ error: 'confirm must be "DELETE"' }, 400)

  const user = await appUserForAuthUser(admin, authUser.id)
  const authIds = new Set<string>([authUser.id])
  if (user) {
    const { data: links } = await admin.from('user_auth_links').select('auth_user_id').eq('user_id', user.id)
    for (const link of links ?? []) authIds.add(link.auth_user_id as string)
    if (typeof user.auth_user_id === 'string') authIds.add(user.auth_user_id)

    const { error } = await admin.from('users').delete().eq('id', user.id)
    if (error) {
      console.error('Account row delete failed', error)
      return jsonResponse({ error: "Couldn't delete your account. Try again." }, 500)
    }
  }

  // The account is already gone; a login left behind can't reach anything, so a failure here is logged, not returned.
  for (const authId of authIds) {
    const { error } = await admin.auth.admin.deleteUser(authId)
    if (error && error.status !== 404) console.error('Login delete failed', authId, error)
  }

  return jsonResponse({ ok: true }, 200)
})
