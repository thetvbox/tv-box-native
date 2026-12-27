// Builds APNs requests for the iPhone app: the alert payload, the provider token, and which responses mean a token is gone.

import type { SupabaseClient } from '@supabase/supabase-js'
import { base64UrlToBytes, bytesToBase64Url } from './bytes.ts'

export type ApnsEnvironment = 'sandbox' | 'production'

interface Device {
  token: string
  environment: ApnsEnvironment
}

export interface ApnsCredentials {
  p8: string
  keyId: string
  teamId: string
}

const DEFAULT_TOPIC = 'com.thetvbox.ios'

export interface NotificationRow {
  user_id: string
  actor_username: string
  type: 'follow' | 'follow_request' | 'follow_accepted' | 'show_rated' | 'show_finished'
  show_id: number | null
  show_name: string | null
  show_poster_path: string | null
  rating: number | null
  episode_count: number | null
}

const HOSTS: Record<ApnsEnvironment, string> = {
  sandbox: 'https://api.sandbox.push.apple.com',
  production: 'https://api.push.apple.com',
}

export function apnsURL(environment: ApnsEnvironment, deviceToken: string): string {
  return `${HOSTS[environment]}/3/device/${deviceToken}`
}

/** Title and body in the same words as the in-app list and the web app. */
export function alertFor(n: NotificationRow): { title: string; body: string } {
  const show = n.show_name ?? ''
  if (n.type === 'follow') {
    return { title: 'New follower', body: `@${n.actor_username} started following you` }
  }
  if (n.type === 'follow_request') {
    return { title: 'Follow request', body: `@${n.actor_username} wants to follow you` }
  }
  if (n.type === 'follow_accepted') {
    return { title: 'Request accepted', body: `@${n.actor_username} let you follow them` }
  }
  if (n.type === 'show_rated') {
    return {
      title: `@${n.actor_username} rated a show`,
      body: n.rating != null ? `${show} · ${n.rating.toFixed(1)}★` : show,
    }
  }
  return {
    title: `@${n.actor_username} finished a show`,
    body: n.episode_count ? `${show} · ${n.episode_count} episodes` : show,
  }
}

/** Follows offer Follow Back, requests Accept and Decline, and a friend's rating or finish Add to Watchlist. */
export function categoryFor(n: NotificationRow): string {
  if (n.type === 'follow_request') return 'follow-request'
  if (n.type === 'follow_accepted') return 'person'
  return n.type === 'follow' ? 'follow' : 'show'
}

/** Groups everything about follows together and each show's ratings and finishes together in Notification Center. */
export function threadFor(n: NotificationRow): string {
  return n.type.startsWith('follow') ? 'follows' : `show-${n.show_id ?? 'unknown'}`
}

export function payloadFor(n: NotificationRow, badge: number): Record<string, unknown> {
  return {
    aps: {
      alert: alertFor(n),
      badge,
      sound: 'default',
      'thread-id': threadFor(n),
      'mutable-content': 1,
      category: categoryFor(n),
    },
    type: n.type,
    actor: n.actor_username,
    show_id: n.show_id,
    show_name: n.show_name,
    poster_path: n.show_poster_path,
  }
}

/** Only a 410 means the phone is gone; a bad token more often means the wrong topic or environment, so those phones are kept. */
export function isGoneToken(status: number): boolean {
  return status === 410
}

/** Apple asks for a provider token to be reused for at least 20 minutes and accepts one for an hour. */
const TOKEN_REUSE_SECONDS = 40 * 60
let reusable: { key: string; issuedAt: number; token: string } | undefined

/** The provider token made in the last 40 minutes for this key, or a new one, so warm workers don't trip Apple's 429. */
export async function currentProviderToken(p8: string, keyId: string, teamId: string, now: number): Promise<string> {
  const key = `${teamId}.${keyId}.${p8}`
  if (reusable && reusable.key === key && now - reusable.issuedAt < TOKEN_REUSE_SECONDS) return reusable.token
  const token = await providerToken(p8, keyId, teamId, now)
  reusable = { key, issuedAt: now, token }
  return token
}

/** Drops the reused token after Apple calls it expired, so the next push makes a fresh one. */
export function forgetProviderToken(): void {
  reusable = undefined
}

function base64UrlJSON(value: unknown): string {
  return bytesToBase64Url(new TextEncoder().encode(JSON.stringify(value)))
}

/** The DER bytes of a PKCS#8 .p8 key, whether its line breaks are real or escaped. */
export function pemToDer(pem: string): Uint8Array<ArrayBuffer> {
  return base64UrlToBytes(pem.replace(/\\n/g, '\n').replace(/-----[^-]+-----/g, '').replace(/\s+/g, ''))
}

/** An ES256 provider token signed with the team's APNs auth key. */
export async function providerToken(p8: string, keyId: string, teamId: string, issuedAt: number): Promise<string> {
  const key = await crypto.subtle.importKey('pkcs8', pemToDer(p8), { name: 'ECDSA', namedCurve: 'P-256' }, false, ['sign'])
  const signingInput = `${base64UrlJSON({ alg: 'ES256', kid: keyId })}.${base64UrlJSON({ iss: teamId, iat: issuedAt })}`
  const signature = await crypto.subtle.sign({ name: 'ECDSA', hash: 'SHA-256' }, key, new TextEncoder().encode(signingInput))
  return `${signingInput}.${bytesToBase64Url(new Uint8Array(signature))}`
}

/** The team's APNs auth key, or null until all three secrets are set. */
export function apnsCredentials(): ApnsCredentials | null {
  const p8 = Deno.env.get('APNS_KEY_P8')
  const keyId = Deno.env.get('APNS_KEY_ID')
  const teamId = Deno.env.get('APNS_TEAM_ID')
  return p8 && keyId && teamId ? { p8, keyId, teamId } : null
}

/** Sends one alert to each phone and forgets the phones Apple says are gone. */
async function pushToDevices(
  supabase: SupabaseClient,
  devices: Device[],
  payload: Record<string, unknown>,
  credentials: ApnsCredentials,
): Promise<{ sent: number; removed: number }> {
  const { p8, keyId, teamId } = credentials
  const authorization = `bearer ${await currentProviderToken(p8, keyId, teamId, Math.floor(Date.now() / 1000))}`
  const topic = Deno.env.get('APNS_TOPIC') ?? DEFAULT_TOPIC
  const body = JSON.stringify(payload)

  let sent = 0
  const gone: string[] = []
  await Promise.all(devices.map(async (device) => {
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
        body,
      })
      if (res.ok) {
        sent++
        return
      }
      const reason = ((await res.json().catch(() => ({}))) as { reason?: string }).reason
      if (isGoneToken(res.status)) gone.push(device.token)
      else if (reason === 'ExpiredProviderToken') forgetProviderToken()
      else console.error('APNs refused a push', res.status, reason)
    } catch (err) {
      console.error('APNs request failed', err)
    }
  }))

  if (gone.length > 0) await supabase.from('apns_devices').delete().in('token', gone)
  return { sent, removed: gone.length }
}

/** Sends one alert to every phone these members have; null when the phones couldn't be read, so the caller can try again. */
export async function pushToMembers(
  supabase: SupabaseClient,
  userIds: string[],
  payload: Record<string, unknown>,
  credentials: ApnsCredentials,
): Promise<{ sent: number; removed: number } | null> {
  const { data, error } = await supabase.from('apns_devices').select('token, environment').in('user_id', userIds)
  if (error) {
    console.error('Device lookup failed', error.message)
    return null
  }
  return await pushToDevices(supabase, data as Device[], payload, credentials)
}
