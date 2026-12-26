// Pushes a new member report to the moderators' iPhones, once, so it's reviewed within the 24 hours the Terms of Use promise.

import { serviceClient } from '../_shared/clients.ts'
import { jsonResponse, readJson, servePost } from '../_shared/http.ts'
import { apnsCredentials, pushToMembers } from '../_shared/apns.ts'

// How long after a report is filed it can still be pushed.
const ALERT_WINDOW_MS = 5 * 60 * 1000

const REASONS: Record<string, string> = {
  harassment: 'harassment',
  inappropriate: 'an offensive picture, name, or list',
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
  // Read before claiming too, so a report nobody could be told about stays unalerted rather than looking handled.
  const { data: moderators, error: moderatorError } = await supabase.from('moderators').select('user_id')
  if (moderatorError) throw moderatorError

  const { data, error } = await supabase
    .from('member_reports')
    .update({ alerted_at: new Date().toISOString() })
    .eq('id', id)
    .is('alerted_at', null)
    .gte('created_at', new Date(Date.now() - ALERT_WINDOW_MS).toISOString())
    .select('reason, reported:users!member_reports_reported_id_fkey(username)')
    .maybeSingle()
  if (error) throw error
  const report = data as Report | null
  if (!report) return jsonResponse({ error: 'No recent, unalerted report with that id' }, 404)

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
  const result = await pushToMembers(supabase, moderators.map((moderator) => moderator.user_id), payload, credentials)
  if (result && result.sent > 0) return jsonResponse(result, 200)
  console.error('No moderator was told about report', id)
  await supabase.from('member_reports').update({ alerted_at: null }).eq('id', id)
  return jsonResponse({ error: 'No moderator could be told' }, 503)
})
