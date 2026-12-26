// Tells a member on their iPhone that a friend reacted to something they did, at most once per friend per thing.

import { serviceClient } from '../_shared/clients.ts'
import { jsonResponse, readJson, servePost } from '../_shared/http.ts'
import { apnsCredentials, pushToMembers } from '../_shared/apns.ts'
import { type ReactionPush, reactionPayload } from '../_shared/reaction_push.ts'

// What Postgres calls a row that's already there.
const ALREADY_CLAIMED = '23505'

servePost(async (req) => {
  const body = await readJson(req)
  const id = typeof body?.id === 'string' ? body.id : null
  if (!id) return jsonResponse({ error: 'A reaction id is required' }, 400)

  const credentials = apnsCredentials()
  if (!credentials) {
    console.error('APNs credentials are not set; no reaction push sent')
    return jsonResponse({ error: 'APNs is not set up' }, 503)
  }

  const supabase = serviceClient()
  const { data, error } = await supabase.rpc('reaction_push', { p_reaction_id: id })
  if (error) {
    console.error('Reaction push lookup failed', error.message)
    return jsonResponse({ error: 'The reaction could not be read' }, 500)
  }
  const push = (data as ReactionPush[])[0]
  // Nothing to tell when the reaction is to something the member never did.
  if (!push?.about) return jsonResponse({ sent: 0 }, 200)

  // Claimed first, so a reaction taken back and left again, or a retried call, never pushes twice.
  const claim = { reactor_id: push.reactor_id, event_user_id: push.recipient_id, event_key: push.event_key }
  const { error: claimError } = await supabase.from('reaction_pushes').insert(claim)
  if (claimError?.code === ALREADY_CLAIMED) return jsonResponse({ sent: 0 }, 200)
  if (claimError) throw claimError

  const result = await pushToMembers(supabase, [push.recipient_id], reactionPayload(push), credentials)
  if (result) return jsonResponse(result, 200)
  await supabase.from('reaction_pushes').delete().match(claim)
  return jsonResponse({ error: 'The phones could not be read' }, 503)
})
