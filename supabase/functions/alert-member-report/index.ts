// Pushes a new member report to the moderators' iPhones, once, so it's reviewed within the 24 hours the Terms of Use promise.

import { jsonResponse, readJson, servePost, serviceClient } from '../_shared/native.ts'
import { apnsCredentials, type Device, pushToDevices } from '../_shared/apns.ts'

// How long after a report is filed it can still be pushed.
const ALERT_WINDOW_MS = 5 * 60 * 1000

const REASONS: Record<string, string> = {
  harassment: 'harassment',
  inappropriate: 'an offensive name, list, or profile',
  spam: 'spam or a fake account',
  other: 'something else',
}

interface Report {
  reason: string
  reported: { username: string }
}

servePost(async (req) => {
  const id = (await readJson(req))?.id
  if (typeof id !== 'string' || !id) return jsonResponse({ error: 'A report id is required' }, 400)

  // Checked before claiming, so a missing secret leaves the report to be alerted once the key is set.
  const credentials = apnsCredentials()
  if (!credentials) {
    console.error('APNs credentials are not set; no report alert sent')
    return jsonResponse({ error: 'APNs is not set up' }, 503)
  }

  const supabase = serviceClient()
  const { data } = await supabase
    .from('member_reports')
    .update({ alerted_at: new Date().toISOString() })
    .eq('id', id)
    .is('alerted_at', null)
    .gte('created_at', new Date(Date.now() - ALERT_WINDOW_MS).toISOString())
    .select('reason, reported:users!member_reports_reported_id_fkey(username)')
    .maybeSingle()
  const report = data as Report | null
  if (!report) return jsonResponse({ error: 'No recent, unalerted report with that id' }, 404)

  const { data: moderators } = await supabase.from('moderators').select('user_id')
  const { data: devices } = await supabase
    .from('apns_devices')
    .select('token, environment')
    .in('user_id', (moderators ?? []).map((m) => m.user_id))

  const payload = {
    aps: {
      alert: {
        title: 'New Member Report',
        body: `@${report.reported.username} was reported for ${REASONS[report.reason]}. Review it within 24 hours.`,
      },
      sound: 'default',
      'thread-id': 'member-reports',
    },
  }
  return jsonResponse(await pushToDevices(supabase, (devices ?? []) as Device[], payload, credentials), 200)
})
