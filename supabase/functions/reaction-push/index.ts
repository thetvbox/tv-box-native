// Tells a member on their iPhone that a friend reacted to something they did, at most once per friend per thing.

import { jsonResponse, readJson, servePost, serviceClient } from '../_shared/native.ts'
import { apnsCredentials, type Device, pushToDevices } from '../_shared/apns.ts'
import { type ReactionPush, reactionPayload } from '../_shared/reaction_push.ts'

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
  if (!push) return jsonResponse({ sent: 0 }, 200)

  // Claimed first, so a reaction taken back and left again, or a retried call, never pushes twice.
  const { error: claimError } = await supabase.from('reaction_pushes')
    .insert({ reactor_id: push.reactor_id, event_user_id: push.recipient_id, event_key: push.event_key })
  if (claimError) return jsonResponse({ sent: 0 }, 200)

  const { data: devices } = await supabase.from('apns_devices').select('token, environment').eq('user_id', push.recipient_id)
  const result = await pushToDevices(supabase, (devices ?? []) as Device[], reactionPayload(push), credentials)
  return jsonResponse(result, 200)
})
