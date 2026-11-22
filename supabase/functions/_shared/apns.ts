// Builds APNs requests for the iPhone app: the alert payload, the provider token, and which responses mean a token is gone.

import { base64UrlToBytes, bytesToBase64Url } from './native.ts'

export type ApnsEnvironment = 'sandbox' | 'production'

export interface NotificationRow {
  user_id: string
  actor_username: string
  type: 'follow' | 'show_rated' | 'show_finished'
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

/** Follows offer Follow Back; a friend's rating or finish offers Add to Watchlist. */
export function categoryFor(n: NotificationRow): string {
  return n.type === 'follow' ? 'follow' : 'show'
}

/** Groups follows together and each show's ratings and finishes together in Notification Center. */
export function threadFor(n: NotificationRow): string {
  return n.type === 'follow' ? 'follows' : `show-${n.show_id ?? 'unknown'}`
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

/**
 * Only a 410 means the phone no longer takes pushes. A bad or wrong-topic token more often means a mistyped topic or a
 * build signed for the other environment, which would otherwise wipe every phone, so those are logged and kept.
 */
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
