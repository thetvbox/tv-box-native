// Sends each member a Sunday push about what the people they follow watched that week, at most once a week.

import { jsonResponse, servePost, serviceClient } from '../_shared/native.ts'
import { apnsCredentials, type Device, pushToDevices } from '../_shared/apns.ts'
import { DAY_MS, type DigestEntry, digestPayload, WEEK_DAYS, weekStart } from '../_shared/weekly_digest.ts'

servePost(async () => {
  const credentials = apnsCredentials()
  if (!credentials) {
    console.error('APNs credentials are not set; no weekly digest sent')
    return jsonResponse({ error: 'APNs is not set up' }, 503)
  }

  const supabase = serviceClient()
  const now = new Date()
  const since = new Date(now.getTime() - WEEK_DAYS * DAY_MS).toISOString()
  const { data, error } = await supabase.rpc('weekly_digest_entries', { p_since: since })
  if (error) {
    console.error('Digest entries failed', error.message)
    return jsonResponse({ error: 'The week could not be read' }, 500)
  }

  const byRecipient = Map.groupBy(data as DigestEntry[], (entry) => entry.recipient_id)
  const totals = { recipients: 0, sent: 0, removed: 0 }
  for (const [recipient, entries] of byRecipient) {
    // Claimed first, so a retried run skips everyone it already reached this week.
    const { error: claimError } = await supabase.from('weekly_digests').insert({ user_id: recipient, week_start: weekStart(now) })
    if (claimError) continue
    const { data: devices } = await supabase.from('apns_devices').select('token, environment').eq('user_id', recipient)
    const result = await pushToDevices(supabase, (devices ?? []) as Device[], digestPayload(entries), credentials)
    totals.recipients += 1
    totals.sent += result.sent
    totals.removed += result.removed
  }
  return jsonResponse(totals, 200)
})
