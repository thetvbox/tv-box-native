// Builds APNs requests for the iPhone app: the alert payload, the provider token, and which responses mean a token is gone.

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
    },
    type: n.type,
    actor: n.actor_username,
    show_id: n.show_id,
    poster_path: n.show_poster_path,
  }
}

/** A 410, or a 400 saying the token is wrong for this app, means the phone no longer takes pushes. */
export function isGoneToken(status: number, reason: string | undefined): boolean {
  return status === 410 || (status === 400 && (reason === 'BadDeviceToken' || reason === 'DeviceTokenNotForTopic'))
}

function base64Url(bytes: Uint8Array): string {
  let binary = ''
  for (const byte of bytes) binary += String.fromCharCode(byte)
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '')
}

function base64UrlJSON(value: unknown): string {
  return base64Url(new TextEncoder().encode(JSON.stringify(value)))
}

/** The DER bytes of a PKCS#8 .p8 key, whether its line breaks are real or escaped. */
export function pemToDer(pem: string): Uint8Array<ArrayBuffer> {
  const body = pem.replace(/\\n/g, '\n').replace(/-----[^-]+-----/g, '').replace(/\s+/g, '')
  const binary = atob(body)
  const der = new Uint8Array(binary.length)
  for (let i = 0; i < binary.length; i++) der[i] = binary.charCodeAt(i)
  return der
}

/** An ES256 provider token signed with the team's APNs auth key. */
export async function providerToken(p8: string, keyId: string, teamId: string, issuedAt: number): Promise<string> {
  const key = await crypto.subtle.importKey('pkcs8', pemToDer(p8), { name: 'ECDSA', namedCurve: 'P-256' }, false, ['sign'])
  const signingInput = `${base64UrlJSON({ alg: 'ES256', kid: keyId })}.${base64UrlJSON({ iss: teamId, iat: issuedAt })}`
  const signature = await crypto.subtle.sign({ name: 'ECDSA', hash: 'SHA-256' }, key, new TextEncoder().encode(signingInput))
  return `${signingInput}.${base64Url(new Uint8Array(signature))}`
}
