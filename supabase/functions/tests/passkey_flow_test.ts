// Integration tests against the local stack; the run commands are in the README.

import { assert, assertEquals, assertNotEquals } from 'jsr:@std/assert@1'
import { createClient } from 'jsr:@supabase/supabase-js@2'
import { base64UrlToBytes, bytesToBase64Url, RP_ID, RP_ORIGIN, uuidToBytes } from '../_shared/native.ts'

const url = Deno.env.get('SUPABASE_URL') ?? 'http://127.0.0.1:54321'
const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!
const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!

const admin = createClient(url, serviceKey, { auth: { persistSession: false } })
// ---- software authenticator -------------------------------------------------------------

type Cbor = number | string | Uint8Array | Map<number, Cbor> | { [key: string]: Cbor }

// Minimal CBOR encoder (definite lengths under 65536) producing the exact byte strings WebAuthn expects.
function cborEncode(value: Cbor): Uint8Array {
  const head = (major: number, n: number): number[] =>
    n < 24 ? [(major << 5) | n] : n < 256 ? [(major << 5) | 24, n] : [(major << 5) | 25, n >> 8, n & 0xff]
  if (typeof value === 'number') return new Uint8Array(value >= 0 ? head(0, value) : head(1, -1 - value))
  if (typeof value === 'string') {
    const bytes = new TextEncoder().encode(value)
    return concat(new Uint8Array(head(3, bytes.length)), bytes)
  }
  if (value instanceof Uint8Array) return concat(new Uint8Array(head(2, value.length)), value)
  const entries: [Cbor, Cbor][] = value instanceof Map ? [...value.entries()] : Object.entries(value)
  return concat(new Uint8Array(head(5, entries.length)), ...entries.flatMap(([k, v]) => [cborEncode(k), cborEncode(v)]))
}

function concat(...parts: Uint8Array[]): Uint8Array<ArrayBuffer> {
  const out = new Uint8Array(parts.reduce((n, p) => n + p.length, 0))
  let offset = 0
  for (const part of parts) {
    out.set(part, offset)
    offset += part.length
  }
  return out
}

async function sha256(data: Uint8Array<ArrayBuffer>): Promise<Uint8Array<ArrayBuffer>> {
  return new Uint8Array(await crypto.subtle.digest('SHA-256', data))
}

function rawSignatureToDer(raw: Uint8Array): Uint8Array<ArrayBuffer> {
  const encodeInt = (bytes: Uint8Array): number[] => {
    let start = 0
    while (start < bytes.length - 1 && bytes[start] === 0) start++
    let value = Array.from(bytes.slice(start))
    if (value[0] & 0x80) value = [0, ...value]
    return [0x02, value.length, ...value]
  }
  const r = encodeInt(raw.slice(0, 32))
  const s = encodeInt(raw.slice(32))
  return new Uint8Array([0x30, r.length + s.length, ...r, ...s])
}

class SoftAuthenticator {
  readonly credentialId = crypto.getRandomValues(new Uint8Array(32))
  counter = 0
  private constructor(private keyPair: CryptoKeyPair) {}

  static async create() {
    const keyPair = await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign', 'verify'])
    return new SoftAuthenticator(keyPair)
  }

  get credentialIdB64() {
    return bytesToBase64Url(this.credentialId)
  }

  async coseKey(): Promise<Uint8Array<ArrayBuffer>> {
    const jwk = await crypto.subtle.exportKey('jwk', this.keyPair.publicKey)
    const key = new Map<number, Cbor>([
      [1, 2],
      [3, -7],
      [-1, 1],
      [-2, base64UrlToBytes(jwk.x!)],
      [-3, base64UrlToBytes(jwk.y!)],
    ])
    return concat(cborEncode(key))
  }

  private clientData(type: string, challenge: string): Uint8Array<ArrayBuffer> {
    return new TextEncoder().encode(JSON.stringify({ type, challenge, origin: RP_ORIGIN, crossOrigin: false }))
  }

  async register(options: { challenge: string }) {
    const rpIdHash = await sha256(new TextEncoder().encode(RP_ID))
    const credentialIdLength = new Uint8Array([0, this.credentialId.length])
    const authData = concat(
      rpIdHash,
      new Uint8Array([0x45]),
      new Uint8Array(4),
      new Uint8Array(16),
      credentialIdLength,
      this.credentialId,
      await this.coseKey(),
    )
    const attestationObject = cborEncode({ fmt: 'none', attStmt: {}, authData })
    return {
      id: this.credentialIdB64,
      rawId: this.credentialIdB64,
      type: 'public-key',
      response: {
        clientDataJSON: bytesToBase64Url(this.clientData('webauthn.create', options.challenge)),
        attestationObject: bytesToBase64Url(attestationObject),
        transports: ['internal'],
      },
      clientExtensionResults: {},
    }
  }

  async assert(options: { challenge: string }, userId: string, tamperSignature = false) {
    this.counter++
    const counterBytes = new Uint8Array(4)
    new DataView(counterBytes.buffer).setUint32(0, this.counter)
    const authData = concat(await sha256(new TextEncoder().encode(RP_ID)), new Uint8Array([0x05]), counterBytes)
    const clientDataJSON = this.clientData('webauthn.get', options.challenge)
    const signed = concat(authData, await sha256(clientDataJSON))
    const raw = new Uint8Array(await crypto.subtle.sign({ name: 'ECDSA', hash: 'SHA-256' }, this.keyPair.privateKey, signed))
    if (tamperSignature) raw[10] ^= 0xff
    return {
      id: this.credentialIdB64,
      rawId: this.credentialIdB64,
      type: 'public-key',
      response: {
        clientDataJSON: bytesToBase64Url(clientDataJSON),
        authenticatorData: bytesToBase64Url(authData),
        signature: bytesToBase64Url(rawSignatureToDer(raw)),
        userHandle: bytesToBase64Url(uuidToBytes(userId)),
      },
      clientExtensionResults: {},
    }
  }
}

// ---- helpers ----------------------------------------------------------------------------

async function callFunction(name: string, body: unknown, token = anonKey, extraHeaders: Record<string, string> = {}) {
  const res = await fetch(`${url}/functions/v1/${name}`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json', apikey: anonKey, ...extraHeaders },
    body: JSON.stringify(body),
  })
  return { status: res.status, body: await res.json().catch(() => ({})) }
}

const created: { authIds: string[]; userIds: string[] } = { authIds: [], userIds: [] }

function uniqueEmail(label: string) {
  return `${label}-${crypto.randomUUID().slice(0, 8)}@test.dev`
}

async function createAuthUser(email: string) {
  const { data, error } = await admin.auth.admin.createUser({ email, email_confirm: true })
  assert(!error, error?.message)
  created.authIds.push(data.user.id)
  return data.user.id
}

async function sessionToken(email: string): Promise<{ token: string; authUserId: string }> {
  const { data } = await admin.auth.admin.generateLink({ type: 'magiclink', email })
  const anon = createClient(url, anonKey, { auth: { persistSession: false } })
  const { data: verified, error } = await anon.auth.verifyOtp({ token_hash: data.properties!.hashed_token, type: 'magiclink' })
  assert(!error && verified.session, error?.message)
  return { token: verified.session.access_token, authUserId: verified.user!.id }
}

async function createAccount(label: string, { withAuthIdentity }: { withAuthIdentity: boolean }) {
  const email = uniqueEmail(label)
  const username = `${label}_${crypto.randomUUID().slice(0, 6)}`
  const authUserId = withAuthIdentity ? await createAuthUser(email) : null
  const { data, error } = await admin
    .from('users')
    .insert({ email, username, auth_user_id: authUserId })
    .select('*')
    .single()
  assert(!error, error?.message)
  created.userIds.push(data.id)
  if (authUserId) await admin.from('user_auth_links').insert({ auth_user_id: authUserId, user_id: data.id, provider: 'email' })
  return { user: data as { id: string; email: string; username: string }, authUserId }
}

async function storePasskey(userId: string, authenticator: SoftAuthenticator) {
  await admin.from('webauthn_credentials').insert({
    user_id: userId,
    credential_id: authenticator.credentialIdB64,
    public_key: bytesToBase64Url(await authenticator.coseKey()),
    counter: 0,
    transports: ['internal'],
  })
}

async function registerPasskey(token: string, authenticator: SoftAuthenticator) {
  const opts = await callFunction('passkey-register-options', {}, token)
  assertEquals(opts.status, 200)
  const verify = await callFunction('passkey-register-verify', { response: await authenticator.register(opts.body.options) }, token)
  return verify
}

/** A made-up caller address, so each test gets its own sign-in rate limit. */
function testClient() {
  return { 'x-forwarded-for': `198.51.100.${Math.floor(Math.random() * 250) + 1}, 10.0.0.1` }
}

async function login(authenticator: SoftAuthenticator, userId: string, tamper = false) {
  const opts = await callFunction('passkey-login-options', {}, anonKey, testClient())
  assertEquals(opts.status, 200)
  assertEquals(opts.body.options.allowCredentials?.length ?? 0, 0)
  const response = await authenticator.assert(opts.body.options, userId, tamper)
  return { challengeId: opts.body.challenge_id as string, response }
}

// ---- tests ------------------------------------------------------------------------------

Deno.test('passkey-register-options rejects a request without a user session', async () => {
  const res = await callFunction('passkey-register-options', {}, anonKey)
  assertEquals(res.status, 401)
})

Deno.test('register then sign in: session is minted for the right account and the counter is bumped', async () => {
  const { user, authUserId } = await createAccount('flow', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  const authenticator = await SoftAuthenticator.create()

  assertEquals((await registerPasskey(token, authenticator)).status, 200)

  const { challengeId, response } = await login(authenticator, user.id)
  const result = await callFunction('passkey-login-verify', { challenge_id: challengeId, response })
  assertEquals(result.status, 200)
  assert(result.body.access_token && result.body.refresh_token)

  const anon = createClient(url, anonKey, { auth: { persistSession: false } })
  const { data } = await anon.auth.getUser(result.body.access_token)
  assertEquals(data.user?.id, authUserId)

  const { data: credential } = await admin.from('webauthn_credentials').select('counter, last_used_at').eq('credential_id', authenticator.credentialIdB64).single()
  assertEquals(credential?.counter, 1)
  assert(credential?.last_used_at)
})

Deno.test('a challenge is single use: replaying a verified assertion fails', async () => {
  const { user } = await createAccount('replay', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  const authenticator = await SoftAuthenticator.create()
  await registerPasskey(token, authenticator)

  const { challengeId, response } = await login(authenticator, user.id)
  assertEquals((await callFunction('passkey-login-verify', { challenge_id: challengeId, response })).status, 200)
  assertEquals((await callFunction('passkey-login-verify', { challenge_id: challengeId, response })).status, 400)
})

Deno.test('a tampered signature is rejected and no session is returned', async () => {
  const { user } = await createAccount('badsig', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  const authenticator = await SoftAuthenticator.create()
  await registerPasskey(token, authenticator)

  const { challengeId, response } = await login(authenticator, user.id, true)
  const result = await callFunction('passkey-login-verify', { challenge_id: challengeId, response })
  assertEquals(result.status, 401)
  assertEquals(result.body.access_token, undefined)
})

Deno.test('an expired challenge is rejected', async () => {
  const { user } = await createAccount('expired', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  const authenticator = await SoftAuthenticator.create()
  await registerPasskey(token, authenticator)

  const { challengeId, response } = await login(authenticator, user.id)
  await admin.from('passkey_login_challenges').update({ expires_at: new Date(Date.now() - 1000).toISOString() }).eq('id', challengeId)
  assertEquals((await callFunction('passkey-login-verify', { challenge_id: challengeId, response })).status, 400)
})

Deno.test('a web-only account (no auth identity yet) gets an identity, a link, and users.auth_user_id on first native sign-in', async () => {
  const { user } = await createAccount('webonly', { withAuthIdentity: false })
  const authenticator = await SoftAuthenticator.create()
  await storePasskey(user.id, authenticator)

  const { challengeId, response } = await login(authenticator, user.id)
  const result = await callFunction('passkey-login-verify', { challenge_id: challengeId, response })
  assertEquals(result.status, 200)

  const anon = createClient(url, anonKey, { auth: { persistSession: false } })
  const { data } = await anon.auth.getUser(result.body.access_token)
  assertEquals(data.user?.email, user.email)
  created.authIds.push(data.user!.id)

  const { data: link } = await admin.from('user_auth_links').select('user_id, provider').eq('auth_user_id', data.user!.id).single()
  assertEquals(link?.user_id, user.id)
  assertEquals(link?.provider, 'passkey')
  const { data: row } = await admin.from('users').select('auth_user_id').eq('id', user.id).single()
  assertEquals(row?.auth_user_id, data.user!.id)
})

Deno.test('sign-in is refused when an unlinked login already owns the account email', async () => {
  const { user } = await createAccount('squatted', { withAuthIdentity: false })
  await createAuthUser(user.email)
  const authenticator = await SoftAuthenticator.create()
  await storePasskey(user.id, authenticator)

  const { challengeId, response } = await login(authenticator, user.id)
  const result = await callFunction('passkey-login-verify', { challenge_id: challengeId, response })
  assertEquals(result.status, 409)
  assertEquals(result.body.access_token, undefined)
})

Deno.test('sign-in uses the login linked to the account, not the users.email value', async () => {
  const { user, authUserId } = await createAccount('rebound', { withAuthIdentity: true })
  const authenticator = await SoftAuthenticator.create()
  await storePasskey(user.id, authenticator)
  const victimEmail = uniqueEmail('victim')
  await createAuthUser(victimEmail)
  await admin.from('users').update({ email: victimEmail }).eq('id', user.id)

  const { challengeId, response } = await login(authenticator, user.id)
  const result = await callFunction('passkey-login-verify', { challenge_id: challengeId, response })
  assertEquals(result.status, 200)
  const anon = createClient(url, anonKey, { auth: { persistSession: false } })
  const { data } = await anon.auth.getUser(result.body.access_token)
  assertEquals(data.user?.id, authUserId)
})

Deno.test('link-account links an Apple-style identity to an existing account', async () => {
  const { user } = await createAccount('target', { withAuthIdentity: true })
  const secondary = await sessionToken(user.email)
  const relayEmail = uniqueEmail('relay')
  await createAuthUser(relayEmail)
  const primary = await sessionToken(relayEmail)

  const result = await callFunction('link-account', { secondary_access_token: secondary.token }, primary.token)
  assertEquals(result.status, 200)
  assertEquals(result.body.user.id, user.id)

  const { data: link } = await admin.from('user_auth_links').select('user_id').eq('auth_user_id', primary.authUserId).single()
  assertEquals(link?.user_id, user.id)
})

Deno.test('link-account rejects a bad secondary token, the same identity twice, and an identity linked elsewhere', async () => {
  const { user: a } = await createAccount('acct_a', { withAuthIdentity: true })
  const { user: b } = await createAccount('acct_b', { withAuthIdentity: true })
  const sessionA = await sessionToken(a.email)
  const sessionB = await sessionToken(b.email)

  assertEquals((await callFunction('link-account', { secondary_access_token: 'not-a-token' }, sessionA.token)).status, 401)
  assertEquals((await callFunction('link-account', { secondary_access_token: sessionA.token }, sessionA.token)).status, 400)
  assertEquals((await callFunction('link-account', { secondary_access_token: sessionB.token }, sessionA.token)).status, 409)
  const { data: link } = await admin.from('user_auth_links').select('user_id').eq('auth_user_id', sessionA.authUserId).single()
  assertNotEquals(link?.user_id, b.id)
})

Deno.test('an assertion whose user handle names a different account is rejected', async () => {
  const { user } = await createAccount('handle', { withAuthIdentity: true })
  const { user: other } = await createAccount('handleother', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  const authenticator = await SoftAuthenticator.create()
  await registerPasskey(token, authenticator)

  const { challengeId, response } = await login(authenticator, other.id)
  const result = await callFunction('passkey-login-verify', { challenge_id: challengeId, response })
  assertEquals(result.status, 401)
  assertEquals(result.body.access_token, undefined)
})

Deno.test('passkey-register-verify rejects a response without a challenge, and a tampered one', async () => {
  const { user } = await createAccount('regfail', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  const authenticator = await SoftAuthenticator.create()

  const noChallenge = await callFunction('passkey-register-verify', { response: await authenticator.register({ challenge: 'bm9wZQ' }) }, token)
  assertEquals(noChallenge.status, 400)

  const opts = await callFunction('passkey-register-options', {}, token)
  const registration = await authenticator.register(opts.body.options)
  registration.response.clientDataJSON = bytesToBase64Url(new TextEncoder().encode('{"type":"webauthn.create","challenge":"wrong","origin":"https://evil.test"}'))
  const tampered = await callFunction('passkey-register-verify', { response: registration }, token)
  assertEquals(tampered.status, 400)

  const { count } = await admin.from('webauthn_credentials').select('id', { count: 'exact', head: true }).eq('user_id', user.id)
  assertEquals(count, 0)
})

Deno.test('passkey-register-verify rejects a request without a user session', async () => {
  const authenticator = await SoftAuthenticator.create()
  const res = await callFunction('passkey-register-verify', { response: await authenticator.register({ challenge: 'bm9wZQ' }) }, anonKey)
  assertEquals(res.status, 401)
})

Deno.test('one caller can only hold a few open sign-in challenges at a time', async () => {
  const client = { 'x-forwarded-for': `203.0.113.${Math.floor(Math.random() * 250) + 1}` }
  for (let i = 0; i < 10; i++) {
    assertEquals((await callFunction('passkey-login-options', {}, anonKey, client)).status, 200)
  }
  const limited = await callFunction('passkey-login-options', {}, anonKey, client)
  assertEquals(limited.status, 429)
  assertEquals((await callFunction('passkey-login-options', {}, anonKey, testClient())).status, 200)
  await admin.from('passkey_login_challenges').delete().not('id', 'is', null)
})

Deno.test('a caller behind Cloudflare cannot escape the limit by forging x-forwarded-for', async () => {
  const address = `192.0.2.${Math.floor(Math.random() * 250) + 1}`
  for (let i = 0; i < 10; i++) {
    const forged = { 'cf-connecting-ip': address, 'x-forwarded-for': `10.9.${i}.1, ${address}` }
    assertEquals((await callFunction('passkey-login-options', {}, anonKey, forged)).status, 200)
  }
  const limited = await callFunction('passkey-login-options', {}, anonKey, { 'cf-connecting-ip': address, 'x-forwarded-for': '10.9.99.1' })
  assertEquals(limited.status, 429)
  await admin.from('passkey_login_challenges').delete().not('id', 'is', null)
})

Deno.test('link-account finds a web account whose email was saved in mixed case', async () => {
  const email = uniqueEmail('mixedcase')
  const { data, error } = await admin.from('users')
    .insert({ email: email.replace(/^m/, 'M'), username: `mixed_${crypto.randomUUID().slice(0, 6)}` }).select('id').single()
  assert(!error, error?.message)
  created.userIds.push(data.id)
  const relay = uniqueEmail('relay')
  await createAuthUser(relay)
  const primary = await sessionToken(relay)
  await createAuthUser(email)
  const secondary = await sessionToken(email)

  const result = await callFunction('link-account', { secondary_access_token: secondary.token }, primary.token)

  assertEquals(result.status, 200)
  assertEquals(result.body.user.id, data.id)
})

Deno.test('delete-account refuses a call without a session or without the confirmation', async () => {
  const { user } = await createAccount('delkeep', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)

  assertEquals((await callFunction('delete-account', { confirm: 'DELETE' }, anonKey)).status, 401)
  assertEquals((await callFunction('delete-account', {}, token)).status, 400)
  const { data } = await admin.from('users').select('id').eq('id', user.id).maybeSingle()
  assertEquals(data?.id, user.id)
})

Deno.test('delete-account removes the account, everything that belongs to it, and its logins, and nobody else', async () => {
  const { user, authUserId } = await createAccount('delgone', { withAuthIdentity: true })
  const { user: friend } = await createAccount('delfriend', { withAuthIdentity: true })
  await admin.from('follows').insert([
    { follower_id: user.id, followed_id: friend.id },
    { follower_id: friend.id, followed_id: user.id },
  ])
  const { token } = await sessionToken(user.email)
  await registerPasskey(token, await SoftAuthenticator.create())

  const result = await callFunction('delete-account', { confirm: 'DELETE' }, token)

  assertEquals(result.status, 200)
  assertEquals((await admin.from('users').select('id').eq('id', user.id).maybeSingle()).data, null)
  const { count: follows } = await admin.from('follows').select('follower_id', { count: 'exact', head: true })
    .or(`follower_id.eq.${user.id},followed_id.eq.${user.id}`)
  assertEquals(follows, 0)
  const { count: passkeys } = await admin.from('webauthn_credentials').select('id', { count: 'exact', head: true }).eq('user_id', user.id)
  assertEquals(passkeys, 0)
  assertEquals((await admin.auth.admin.getUserById(authUserId!)).data.user, null)
  assertEquals((await admin.from('users').select('id').eq('id', friend.id).maybeSingle()).data?.id, friend.id)
})

Deno.test('cleanup', async () => {
  await admin.from('users').delete().in('id', created.userIds)
  for (const id of created.authIds) await admin.auth.admin.deleteUser(id)
})
