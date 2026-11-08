// APNs payload and token tests, plus send-apns against the local stack; the run commands are in the README.

import { assert, assertEquals } from 'jsr:@std/assert@1'
import { createClient } from 'jsr:@supabase/supabase-js@2'
import { alertFor, apnsURL, isGoneToken, type NotificationRow, payloadFor, pemToDer, providerToken, threadFor } from '../_shared/apns.ts'

const url = Deno.env.get('SUPABASE_URL') ?? 'http://127.0.0.1:54321'
const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''

function row(overrides: Partial<NotificationRow> = {}): NotificationRow {
  return {
    user_id: crypto.randomUUID(),
    actor_username: 'ada',
    type: 'show_rated',
    show_id: 95396,
    show_name: 'Severance',
    show_poster_path: '/poster.jpg',
    rating: 4.5,
    episode_count: null,
    ...overrides,
  }
}

function decodeSegment(segment: string): Record<string, unknown> {
  const base64 = segment.replace(/-/g, '+').replace(/_/g, '/')
  return JSON.parse(atob(base64 + '='.repeat((4 - (base64.length % 4)) % 4)))
}

function bytesFromBase64Url(segment: string): Uint8Array<ArrayBuffer> {
  const base64 = segment.replace(/-/g, '+').replace(/_/g, '/')
  const binary = atob(base64 + '='.repeat((4 - (base64.length % 4)) % 4))
  const bytes = new Uint8Array(binary.length)
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i)
  return bytes
}

Deno.test('alerts use the same words as the app and the web', () => {
  assertEquals(alertFor(row({ type: 'follow' })), { title: 'New follower', body: '@ada started following you' })
  assertEquals(alertFor(row()), { title: '@ada rated a show', body: 'Severance · 4.5★' })
  assertEquals(alertFor(row({ rating: null })).body, 'Severance')
  assertEquals(alertFor(row({ type: 'show_finished', episode_count: 19 })).body, 'Severance · 19 episodes')
  assertEquals(alertFor(row({ type: 'show_finished', episode_count: null, show_name: null })).body, '')
})

Deno.test('follows share a thread and each show has its own', () => {
  assertEquals(threadFor(row({ type: 'follow' })), 'follows')
  assertEquals(threadFor(row()), 'show-95396')
  assertEquals(threadFor(row({ show_id: null })), 'show-unknown')
})

Deno.test('the payload carries the badge, thread, and what the app needs to open the right screen', () => {
  const payload = payloadFor(row(), 3)
  const aps = payload.aps as Record<string, unknown>
  assertEquals(aps.badge, 3)
  assertEquals(aps.sound, 'default')
  assertEquals(aps['thread-id'], 'show-95396')
  assertEquals(aps['mutable-content'], 1)
  assertEquals(payload.show_id, 95396)
  assertEquals(payload.poster_path, '/poster.jpg')
  assertEquals(payload.actor, 'ada')
})

Deno.test('each environment has its own host', () => {
  assertEquals(apnsURL('production', 'ab'), 'https://api.push.apple.com/3/device/ab')
  assertEquals(apnsURL('sandbox', 'ab'), 'https://api.sandbox.push.apple.com/3/device/ab')
})

Deno.test('only a gone or wrong token is forgotten', () => {
  assert(isGoneToken(410, 'Unregistered'))
  assert(isGoneToken(400, 'BadDeviceToken'))
  assert(isGoneToken(400, 'DeviceTokenNotForTopic'))
  assert(!isGoneToken(400, 'PayloadTooLarge'))
  assert(!isGoneToken(429, 'TooManyRequests'))
  assert(!isGoneToken(500, undefined))
})

Deno.test('the provider token is ES256-signed by the auth key, with escaped line breaks accepted', async () => {
  const keys = await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign', 'verify'])
  const der = new Uint8Array(await crypto.subtle.exportKey('pkcs8', keys.privateKey))
  let binary = ''
  for (const byte of der) binary += String.fromCharCode(byte)
  const pem = `-----BEGIN PRIVATE KEY-----\\n${btoa(binary)}\\n-----END PRIVATE KEY-----`
  assertEquals(pemToDer(pem), der)

  const token = await providerToken(pem, 'KEY123', 'TEAM456', 1_800_000_000)
  const [header, claims, signature] = token.split('.')
  assertEquals(decodeSegment(header), { alg: 'ES256', kid: 'KEY123' })
  assertEquals(decodeSegment(claims), { iss: 'TEAM456', iat: 1_800_000_000 })
  const verified = await crypto.subtle.verify(
    { name: 'ECDSA', hash: 'SHA-256' },
    keys.publicKey,
    bytesFromBase64Url(signature),
    new TextEncoder().encode(`${header}.${claims}`),
  )
  assert(verified)
})

async function callSendApns(init: RequestInit): Promise<Response> {
  return await fetch(`${url}/functions/v1/send-apns`, init)
}

Deno.test('send-apns answers only POSTs that name a notification', async () => {
  const get = await callSendApns({ method: 'GET' })
  assertEquals(get.status, 405)
  await get.body?.cancel()
  const missing = await callSendApns({ method: 'POST', body: JSON.stringify({}) })
  assertEquals(missing.status, 400)
  await missing.body?.cancel()
  const unknown = await callSendApns({ method: 'POST', body: JSON.stringify({ id: crypto.randomUUID() }) })
  assertEquals(unknown.status, 404)
  await unknown.body?.cancel()
})

Deno.test('send-apns claims a notification once, and sends nothing without APNs keys', async () => {
  const admin = createClient(url, serviceKey, { auth: { persistSession: false } })
  const suffix = crypto.randomUUID().slice(0, 8)
  const { data: users, error } = await admin
    .from('users')
    .insert([
      { email: `apns-to-${suffix}@test.dev`, username: `apnsto${suffix}` },
      { email: `apns-from-${suffix}@test.dev`, username: `apnsfrom${suffix}` },
    ])
    .select('id')
  assert(!error, error?.message)
  const [recipient, actor] = users!
  try {
    const { data: notification, error: insertError } = await admin
      .from('notifications')
      .insert({ user_id: recipient.id, actor_id: actor.id, actor_username: `apnsfrom${suffix}`, type: 'follow' })
      .select('id')
      .single()
    assert(!insertError, insertError?.message)

    const first = await callSendApns({ method: 'POST', body: JSON.stringify({ id: notification!.id }) })
    assertEquals(first.status, 200)
    assertEquals(await first.json(), { sent: 0, removed: 0 })
    const again = await callSendApns({ method: 'POST', body: JSON.stringify({ id: notification!.id }) })
    assertEquals(again.status, 404)
    await again.body?.cancel()
  } finally {
    await admin.from('users').delete().in('id', [recipient.id, actor.id])
  }
})
