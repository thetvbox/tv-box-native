import { assert, assertEquals } from 'jsr:@std/assert@1'
import { createClient } from 'jsr:@supabase/supabase-js@2'
import {
  alertFor,
  apnsURL,
  categoryFor,
  currentProviderToken,
  forgetProviderToken,
  isGoneToken,
  type NotificationRow,
  payloadFor,
  pemToDer,
  providerToken,
  threadFor,
} from '../_shared/apns.ts'
import { base64UrlToBytes } from '../_shared/native.ts'
import { type Answer, failing, withFetch } from './fetch_stub.ts'
import { invoke } from './invoke.ts'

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
  return JSON.parse(new TextDecoder().decode(base64UrlToBytes(segment)))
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

Deno.test('follows offer Follow Back and shows offer Add to Watchlist', () => {
  assertEquals(categoryFor(row({ type: 'follow' })), 'follow')
  assertEquals(categoryFor(row()), 'show')
})

Deno.test('the payload carries the badge, thread, and what the app needs to open the right screen', () => {
  const payload = payloadFor(row(), 3)
  const aps = payload.aps as Record<string, unknown>
  assertEquals(aps.badge, 3)
  assertEquals(aps.sound, 'default')
  assertEquals(aps['thread-id'], 'show-95396')
  assertEquals(aps['mutable-content'], 1)
  assertEquals(aps.category, 'show')
  assertEquals(payload.show_id, 95396)
  assertEquals(payload.show_name, 'Severance')
  assertEquals(payload.poster_path, '/poster.jpg')
  assertEquals(payload.actor, 'ada')
})

Deno.test('each environment has its own host', () => {
  assertEquals(apnsURL('production', 'ab'), 'https://api.push.apple.com/3/device/ab')
  assertEquals(apnsURL('sandbox', 'ab'), 'https://api.sandbox.push.apple.com/3/device/ab')
})

Deno.test('only a phone Apple says is gone is forgotten', () => {
  assert(isGoneToken(410))
  assert(!isGoneToken(400))
  assert(!isGoneToken(429))
  assert(!isGoneToken(500))
})

async function signingKey() {
  const keys = await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign', 'verify'])
  const der = new Uint8Array(await crypto.subtle.exportKey('pkcs8', keys.privateKey))
  const pem = `-----BEGIN PRIVATE KEY-----\\n${bytesToBase64(der)}\\n-----END PRIVATE KEY-----`
  return { keys, der, pem }
}

function bytesToBase64(bytes: Uint8Array): string {
  let binary = ''
  for (const byte of bytes) binary += String.fromCharCode(byte)
  return btoa(binary)
}

Deno.test('the provider token is ES256-signed by the auth key, with escaped line breaks accepted', async () => {
  const { keys, der, pem } = await signingKey()
  assertEquals(pemToDer(pem), der)

  const token = await providerToken(pem, 'KEY123', 'TEAM456', 1_800_000_000)
  const [header, claims, signature] = token.split('.')
  assertEquals(decodeSegment(header), { alg: 'ES256', kid: 'KEY123' })
  assertEquals(decodeSegment(claims), { iss: 'TEAM456', iat: 1_800_000_000 })
  const verified = await crypto.subtle.verify(
    { name: 'ECDSA', hash: 'SHA-256' },
    keys.publicKey,
    base64UrlToBytes(signature),
    new TextEncoder().encode(`${header}.${claims}`),
  )
  assert(verified)
})

Deno.test('the provider token is reused for 40 minutes, then remade, and remade at once after Apple expires it', async () => {
  const { pem } = await signingKey()
  const issuedAt = 1_800_000_000
  const first = await currentProviderToken(pem, 'KEY123', 'TEAM456', issuedAt)
  assertEquals(await currentProviderToken(pem, 'KEY123', 'TEAM456', issuedAt + 39 * 60), first)

  const later = await currentProviderToken(pem, 'KEY123', 'TEAM456', issuedAt + 40 * 60)
  assertEquals(decodeSegment(later.split('.')[1]).iat, issuedAt + 40 * 60)

  forgetProviderToken()
  const fresh = await currentProviderToken(pem, 'KEY123', 'TEAM456', issuedAt + 41 * 60)
  assertEquals(decodeSegment(fresh.split('.')[1]).iat, issuedAt + 41 * 60)
})

async function callSendApns(init: RequestInit): Promise<Response> {
  return await invoke('send-apns', init)
}

const admin = createClient(url, serviceKey, { auth: { persistSession: false } })
const sendTo = (id: string) => callSendApns({ method: 'POST', body: JSON.stringify({ id }) })

/** A fresh follow notification from one new member to another, removed with both members afterwards. */
async function withNotification(run: (notificationId: string, recipientId: string) => Promise<void>) {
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
    await run(notification!.id, recipient.id)
  } finally {
    await admin.from('users').delete().in('id', [recipient.id, actor.id])
  }
}

/** Runs with APNs keys set and Apple's servers answering each device token as `answer` says. */
async function withApple(answer: (token: string) => Response, run: (pushes: Request[]) => Promise<void>) {
  const { pem } = await signingKey()
  const keys = { APNS_KEY_P8: pem, APNS_KEY_ID: 'KEY123', APNS_TEAM_ID: 'TEAM456' }
  const pushes: Request[] = []
  const apple: Answer = (request) => {
    if (!new URL(request.url).hostname.endsWith('push.apple.com')) return undefined
    pushes.push(request)
    return answer(request.url.split('/').pop()!)
  }
  for (const [name, value] of Object.entries(keys)) Deno.env.set(name, value)
  try {
    await withFetch(apple, () => run(pushes))
  } finally {
    for (const name of Object.keys(keys)) Deno.env.delete(name)
  }
}

Deno.test('send-apns answers only POSTs that name a notification', async () => {
  const get = await callSendApns({ method: 'GET' })
  assertEquals(get.status, 405)
  await get.body?.cancel()
  const missing = await callSendApns({ method: 'POST', body: JSON.stringify({}) })
  assertEquals(missing.status, 400)
  await missing.body?.cancel()
  await withApple(() => new Response(null, { status: 200 }), async () => {
    const unknown = await callSendApns({ method: 'POST', body: JSON.stringify({ id: crypto.randomUUID() }) })
    assertEquals(unknown.status, 404)
    await unknown.body?.cancel()
  })
})

Deno.test('send-apns leaves a notification unsent without APNs keys, then claims it once they are set', async () => {
  await withNotification(async (id) => {
    const unset = await sendTo(id)
    assertEquals(unset.status, 503)
    await unset.body?.cancel()
    await withApple(() => new Response(null, { status: 200 }), async () => {
      const first = await sendTo(id)
      assertEquals(first.status, 200)
      assertEquals(await first.json(), { sent: 0, removed: 0 })
      const again = await sendTo(id)
      assertEquals(again.status, 404)
      await again.body?.cancel()
    })
  })
})

Deno.test('send-apns treats an id that is not a uuid as no notification', async () => {
  await withApple(() => new Response(null, { status: 200 }), async () => {
    const res = await sendTo('not-a-uuid')
    assertEquals(res.status, 404)
    await res.body?.cancel()
  })
})

Deno.test('send-apns answers a body that is not JSON as naming no notification', async () => {
  const res = await callSendApns({ method: 'POST', body: '{' })
  assertEquals(res.status, 400)
  await res.body?.cancel()
})

Deno.test('send-apns sends nothing when the phones cannot be looked up, and can send it later', async () => {
  await withNotification(async (id, recipientId) => {
    const { error } = await admin.from('apns_devices').insert({ token: '9'.repeat(64), user_id: recipientId, environment: 'sandbox' })
    assert(!error, error?.message)
    await withApple(() => new Response(null, { status: 200 }), async (pushes) => {
      await withFetch(failing('GET', '/rest/v1/apns_devices'), async () => {
        assertEquals(await (await sendTo(id)).json(), { sent: 0, removed: 0 })
      })
      assertEquals(pushes.length, 0)
      assertEquals(await (await sendTo(id)).json(), { sent: 1, removed: 0 })
    })
  })
})

Deno.test('send-apns badges nothing when the unseen count cannot be read', async () => {
  await withNotification(async (id, recipientId) => {
    const { error } = await admin.from('apns_devices').insert({ token: 'f'.repeat(64), user_id: recipientId, environment: 'sandbox' })
    assert(!error, error?.message)
    await withApple(() => new Response(null, { status: 200 }), async (pushes) => {
      await withFetch(failing('HEAD', '/rest/v1/notifications'), async () => {
        assertEquals(await (await sendTo(id)).json(), { sent: 1, removed: 0 })
      })
      assertEquals((await pushes[0].json()).aps.badge, 0)
    })
  })
})

Deno.test('send-apns sends nothing to a member without phones', async () => {
  await withNotification(async (id) => {
    await withApple(() => new Response(null, { status: 200 }), async (pushes) => {
      assertEquals(await (await sendTo(id)).json(), { sent: 0, removed: 0 })
      assertEquals(pushes.length, 0)
    })
  })
})

Deno.test('send-apns pushes to each phone and forgets only the ones Apple says are gone', async () => {
  const tokens = {
    ok: 'a'.repeat(64),
    gone: 'b'.repeat(64),
    wrong: 'c'.repeat(64),
    busy: 'd'.repeat(64),
    down: 'e'.repeat(64),
    expired: '1'.repeat(64),
  }
  const answers: Record<string, () => Response> = {
    [tokens.ok]: () => new Response(null, { status: 200 }),
    [tokens.gone]: () => Response.json({ reason: 'Unregistered' }, { status: 410 }),
    [tokens.wrong]: () => Response.json({ reason: 'BadDeviceToken' }, { status: 400 }),
    [tokens.busy]: () => new Response('not json', { status: 429 }),
    [tokens.expired]: () => Response.json({ reason: 'ExpiredProviderToken' }, { status: 403 }),
    [tokens.down]: () => {
      throw new TypeError('connection reset')
    },
  }
  await withNotification(async (id, recipientId) => {
    const devices = Object.values(tokens).map((token, index) => ({
      token,
      user_id: recipientId,
      environment: index === 0 ? 'sandbox' : 'production',
    }))
    const { error } = await admin.from('apns_devices').insert(devices)
    assert(!error, error?.message)

    await withApple((token) => answers[token](), async (pushes) => {
      assertEquals(await (await sendTo(id)).json(), { sent: 1, removed: 1 })
      assertEquals(pushes.length, 6)
      const sandbox = pushes.find((push) => push.url.endsWith(tokens.ok))!
      assertEquals(new URL(sandbox.url).hostname, 'api.sandbox.push.apple.com')
      assert(sandbox.headers.get('authorization')!.startsWith('bearer '))
      assertEquals(sandbox.headers.get('apns-topic'), 'com.thetvbox.ios')
      const payload = await sandbox.json()
      assertEquals(payload.aps.badge, 1)
      assertEquals(payload.type, 'follow')
    })

    const { data: left } = await admin.from('apns_devices').select('token').eq('user_id', recipientId)
    assertEquals(
      new Set(left!.map((device) => device.token)),
      new Set([tokens.ok, tokens.wrong, tokens.busy, tokens.down, tokens.expired]),
    )
  })
})

const alertReport = (body: unknown) => invoke('alert-member-report', { method: 'POST', body: JSON.stringify(body) })

/** A fresh report of one new member by another, with a third as moderator, removed with all three afterwards. */
async function withReport(run: (reportId: string, moderatorId: string) => Promise<void>) {
  const suffix = crypto.randomUUID().slice(0, 8)
  const { data: users, error } = await admin
    .from('users')
    .insert(['by', 'of', 'mod'].map((role) => ({ email: `report-${role}-${suffix}@test.dev`, username: `report${role}${suffix}` })))
    .select('id')
  assert(!error, error?.message)
  const [reporter, reported, moderator] = users!
  try {
    const { data: report, error: reportError } = await admin
      .from('member_reports')
      .insert({ reporter_id: reporter.id, reported_id: reported.id, reason: 'spam' })
      .select('id')
      .single()
    assert(!reportError, reportError?.message)
    const { error: moderatorError } = await admin.from('moderators').insert({ user_id: moderator.id })
    assert(!moderatorError, moderatorError?.message)
    await run(report!.id, moderator.id)
  } finally {
    await admin.from('users').delete().in('id', users!.map((user) => user.id))
  }
}

Deno.test('alert-member-report answers only POSTs that name a report, and waits for APNs keys', async () => {
  const get = await invoke('alert-member-report', { method: 'GET' })
  assertEquals(get.status, 405)
  await get.body?.cancel()
  const missing = await alertReport({})
  assertEquals(missing.status, 400)
  await missing.body?.cancel()
  const unset = await alertReport({ id: crypto.randomUUID() })
  assertEquals(unset.status, 503)
  await unset.body?.cancel()
  await withApple(() => new Response(null, { status: 200 }), async () => {
    const unknown = await alertReport({ id: crypto.randomUUID() })
    assertEquals(unknown.status, 404)
    await unknown.body?.cancel()
  })
})

Deno.test('alert-member-report pushes a new report to the moderators, once', async () => {
  await withReport(async (id, moderatorId) => {
    const { error } = await admin.from('apns_devices').insert({ token: '7'.repeat(64), user_id: moderatorId, environment: 'sandbox' })
    assert(!error, error?.message)
    await withApple(() => new Response(null, { status: 200 }), async (pushes) => {
      assertEquals(await (await alertReport({ id })).json(), { sent: 1, removed: 0 })
      const { aps } = await pushes[0].json()
      assertEquals(aps.alert.title, 'New Member Report')
      assert(aps.alert.body.endsWith('was reported for spam or a fake account. Review it within 24 hours.'), aps.alert.body)
      assertEquals(aps['thread-id'], 'member-reports')
      const again = await alertReport({ id })
      assertEquals(again.status, 404)
      await again.body?.cancel()
    })
  })
})

Deno.test('alert-member-report sends nothing when the moderators and their phones cannot be read', async () => {
  await withReport(async (id) => {
    await withApple(() => new Response(null, { status: 200 }), async (pushes) => {
      await withFetch(failing('GET', /^\/rest\/v1\/(moderators|apns_devices)/), async () => {
        assertEquals(await (await alertReport({ id })).json(), { sent: 0, removed: 0 })
      })
      assertEquals(pushes.length, 0)
    })
  })
})
