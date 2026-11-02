// Sends an APNs push for a new notifications row to the recipient's iPhones, once, and forgets phones Apple says are gone.

import type { SupabaseClient } from 'jsr:@supabase/supabase-js@2'
import { jsonResponse, readJson, serviceClient } from '../_shared/native.ts'
import { type ApnsEnvironment, apnsURL, isGoneToken, type NotificationRow, payloadFor, providerToken } from '../_shared/apns.ts'

// How long after a notification is created it can still be pushed.
const PUSH_WINDOW_MS = 5 * 60 * 1000
const DEFAULT_TOPIC = 'com.thetvbox.ios'

interface Device {
  token: string
  environment: ApnsEnvironment
}

/** Marks a recent, not-yet-pushed notification as pushed and returns it, so each one is sent at most once. */
async function claim(supabase: SupabaseClient, id: string): Promise<NotificationRow | null> {
  const { data, error } = await supabase
    .from('notifications')
    .update({ apns_pushed_at: new Date().toISOString() })
    .eq('id', id)
    .is('apns_pushed_at', null)
    .gte('created_at', new Date(Date.now() - PUSH_WINDOW_MS).toISOString())
    .select('user_id, actor_username, type, show_id, show_name, show_poster_path, rating, episode_count')
    .maybeSingle()
  if (error) console.error('Notification claim failed', error.message)
  return (data as NotificationRow | null) ?? null
}

async function unseenCount(supabase: SupabaseClient, userId: string): Promise<number> {
  const { count } = await supabase
    .from('notifications')
    .select('id', { count: 'exact', head: true })
    .eq('user_id', userId)
    .is('seen_at', null)
  return count ?? 0
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return jsonResponse({ error: 'Method not allowed' }, 405)
  const id = (await readJson(req))?.id
  if (typeof id !== 'string' || !id) return jsonResponse({ error: 'A notification id is required' }, 400)

  const supabase = serviceClient()
  const notification = await claim(supabase, id)
  if (!notification) return jsonResponse({ error: 'No recent, unsent notification with that id' }, 404)

  const p8 = Deno.env.get('APNS_KEY_P8')
  const keyId = Deno.env.get('APNS_KEY_ID')
  const teamId = Deno.env.get('APNS_TEAM_ID')
  if (!p8 || !keyId || !teamId) {
    console.error('APNs credentials are not set; no push sent')
    return jsonResponse({ sent: 0, removed: 0 }, 200)
  }

  const { data: devices, error } = await supabase
    .from('apns_devices')
    .select('token, environment')
    .eq('user_id', notification.user_id)
  if (error) {
    console.error('Device lookup failed', error.message)
    return jsonResponse({ sent: 0, removed: 0 }, 200)
  }
  if (!devices || devices.length === 0) return jsonResponse({ sent: 0, removed: 0 }, 200)

  const payload = JSON.stringify(payloadFor(notification, await unseenCount(supabase, notification.user_id)))
  const authorization = `bearer ${await providerToken(p8, keyId, teamId, Math.floor(Date.now() / 1000))}`
  const topic = Deno.env.get('APNS_TOPIC') ?? DEFAULT_TOPIC

  let sent = 0
  const gone: string[] = []
  await Promise.all((devices as Device[]).map(async (device) => {
    try {
      const res = await fetch(apnsURL(device.environment, device.token), {
        method: 'POST',
        headers: {
          authorization,
          'apns-topic': topic,
          'apns-push-type': 'alert',
          'apns-priority': '10',
          'content-type': 'application/json',
        },
        body: payload,
      })
      if (res.ok) {
        sent++
        return
      }
      const reason = ((await res.json().catch(() => ({}))) as { reason?: string }).reason
      if (isGoneToken(res.status, reason)) gone.push(device.token)
      else console.error('APNs refused a push', res.status, reason)
    } catch (err) {
      console.error('APNs request failed', err)
    }
  }))

  if (gone.length > 0) await supabase.from('apns_devices').delete().in('token', gone)
  return jsonResponse({ sent, removed: gone.length }, 200)
})
