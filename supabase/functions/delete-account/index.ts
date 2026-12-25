// Deletes the signed-in member's account row (its data cascades) and every login tied to it, on web and iOS at once.

import type { SupabaseClient } from 'jsr:@supabase/supabase-js@2'
import { jsonResponse, readJson, servePost, signedInMember } from '../_shared/native.ts'

const DELETE_CONFIRMATION = 'DELETE'
const PICTURES_BUCKET = 'avatars'

/** Deletes the member's profile pictures; nothing points to them once the account is gone, so a failure is only logged. */
async function deletePictures(admin: SupabaseClient, userId: string): Promise<void> {
  const bucket = admin.storage.from(PICTURES_BUCKET)
  const { data: pictures } = await bucket.list(userId)
  if (!pictures?.length) return
  const { error } = await bucket.remove(pictures.map((picture) => `${userId}/${picture.name}`))
  if (error) console.error('Picture delete failed', userId, error)
}

servePost(async (req) => {
  const caller = await signedInMember(req, 'Sign in to delete your account.')
  if (caller instanceof Response) return caller
  const { admin, authUser, user } = caller

  // The app sends the confirmation only after the member confirms, so a stray call can't delete anything.
  const body = await readJson(req)
  if (body?.confirm !== DELETE_CONFIRMATION) return jsonResponse({ error: 'confirm must be "DELETE"' }, 400)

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
    await deletePictures(admin, user.id)
  }

  // The account is already gone; a login left behind can't reach anything, so a failure here is logged, not returned.
  for (const authId of authIds) {
    const { error } = await admin.auth.admin.deleteUser(authId)
    if (error && error.status !== 404) console.error('Login delete failed', authId, error)
  }

  return jsonResponse({ ok: true }, 200)
})
