import { assert, assertEquals, assertNotEquals } from '@std/assert'
import { base64UrlToBytes, bytesToBase64Url, uuidToBytes } from '../_shared/bytes.ts'
import { RP_ID, RP_ORIGIN } from '../_shared/passkeys.ts'
import { admin, anon, anonKey, sessionToken } from './clients.ts'
import { type Answer, failing, withFetch } from './fetch_stub.ts'
import { invoke } from './invoke.ts'

/** How Apple Passwords names itself in the passkeys it makes. */
const APPLE_PASSWORDS = 'fbfc3007-154e-4ecc-8c0b-6e020557d7bd'

type Cbor = number | string | Uint8Array | Map<number, Cbor> | { [key: string]: Cbor }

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

  /** A none attestation, or with `forgedAttestation` a packed one whose signature is well formed but over the wrong bytes. */
  async register(options: { challenge: string }, forgedAttestation = false) {
    const rpIdHash = await sha256(new TextEncoder().encode(RP_ID))
    const credentialIdLength = new Uint8Array([0, this.credentialId.length])
    const authData = concat(
      rpIdHash,
      new Uint8Array([0x45]),
      new Uint8Array(4),
      uuidToBytes(APPLE_PASSWORDS),
      credentialIdLength,
      this.credentialId,
      await this.coseKey(),
    )
    const forged = new Uint8Array(await crypto.subtle.sign(
      { name: 'ECDSA', hash: 'SHA-256' },
      this.keyPair.privateKey,
      new TextEncoder().encode('not what an attestation signs'),
    ))
    const attestationObject = forgedAttestation
      ? cborEncode({ fmt: 'packed', attStmt: { alg: -7, sig: rawSignatureToDer(forged) }, authData })
      : cborEncode({ fmt: 'none', attStmt: {}, authData })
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

async function callFunction(name: string, body: unknown, token = anonKey, extraHeaders: Record<string, string> = {}) {
  const res = await invoke(name, {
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
  return { user: { ...data, email } as { id: string; email: string; username: string }, authUserId }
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

Deno.test('passkey-register-options rejects a request without a user session', async () => {
  const res = await callFunction('passkey-register-options', {}, anonKey)
  assertEquals(res.status, 401)
})

Deno.test('register then sign in: session is minted for the right account and the counter is bumped', async () => {
  const { user, authUserId } = await createAccount('flow', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  const authenticator = await SoftAuthenticator.create()

  assertEquals((await registerPasskey(token, authenticator)).status, 200)
  const { data: saved } = await admin.from('webauthn_credentials').select('aaguid').eq('credential_id', authenticator.credentialIdB64).single()
  assertEquals(saved?.aaguid, APPLE_PASSWORDS)

  const { challengeId, response } = await login(authenticator, user.id)
  const result = await callFunction('passkey-login-verify', { challenge_id: challengeId, response })
  assertEquals(result.status, 200)
  assert(result.body.access_token && result.body.refresh_token)

  const { data } = await anon().auth.getUser(result.body.access_token)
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

  const { data } = await anon().auth.getUser(result.body.access_token)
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
  const { data } = await anon().auth.getUser(result.body.access_token)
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

Deno.test('link-account will not join an account by email when it already has a login with another email', async () => {
  const { user } = await createAccount('taken', { withAuthIdentity: false })
  const ownerEmail = uniqueEmail('owner')
  const ownerId = await createAuthUser(ownerEmail)
  const { error } = await admin.from('user_auth_links').insert({ auth_user_id: ownerId, user_id: user.id, provider: 'apple' })
  assert(!error, error?.message)
  await createAuthUser(user.email)
  const claimer = await sessionToken(user.email)
  const relay = uniqueEmail('relay')
  await createAuthUser(relay)
  const primary = await sessionToken(relay)

  const result = await callFunction('link-account', { secondary_access_token: claimer.token }, primary.token)

  assertEquals(result.status, 409)
  const { data: link } = await admin.from('user_auth_links').select('user_id').eq('auth_user_id', primary.authUserId).maybeSingle()
  assertEquals(link, null)
})

Deno.test('delete-account removes an older web account found only by its email', async () => {
  const email = uniqueEmail('legacy')
  const { data, error } = await admin.from('users')
    .insert({ email, username: `legacy_${crypto.randomUUID().slice(0, 6)}` }).select('id').single()
  assert(!error, error?.message)
  created.userIds.push(data.id)
  await createAuthUser(email)
  const { token } = await sessionToken(email)

  const result = await callFunction('delete-account', { confirm: 'DELETE' }, token)

  assertEquals(result.status, 200)
  const { data: gone } = await admin.from('users').select('id').eq('id', data.id).maybeSingle()
  assertEquals(gone, null)
})

Deno.test('delete-account removes a login that never made an account', async () => {
  const email = uniqueEmail('delbare')
  const authUserId = await createAuthUser(email)
  const { token } = await sessionToken(email)

  assertEquals((await callFunction('delete-account', { confirm: 'DELETE' }, token)).status, 200)

  assertEquals((await admin.auth.admin.getUserById(authUserId)).data.user, null)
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

/** A picture in the member's folder, as the app saves one. */
async function savePicture(userId: string): Promise<void> {
  const picture = new Blob([new Uint8Array([0xff, 0xd8, 0xff])], { type: 'image/jpeg' })
  const { error } = await admin.storage.from('avatars').upload(`${userId}/${crypto.randomUUID()}.jpg`, picture)
  assertEquals(error, null)
}

async function pictureCount(userId: string): Promise<number> {
  return (await admin.storage.from('avatars').list(userId)).data?.length ?? 0
}

Deno.test("delete-account deletes the member's pictures, and nobody else's", async () => {
  const { user } = await createAccount('delpicture', { withAuthIdentity: true })
  const { user: friend } = await createAccount('keeppicture', { withAuthIdentity: true })
  await savePicture(user.id)
  await savePicture(friend.id)
  const { token } = await sessionToken(user.email)

  assertEquals((await callFunction('delete-account', { confirm: 'DELETE' }, token)).status, 200)

  assertEquals(await pictureCount(user.id), 0)
  assertEquals(await pictureCount(friend.id), 1)
  await admin.storage.from('avatars').remove((await admin.storage.from('avatars').list(friend.id)).data!.map((file) => `${friend.id}/${file.name}`))
})

Deno.test('delete-account still succeeds when the pictures cannot be read or deleted', async () => {
  for (const [name, answer] of [
    ['delunlisted', failing('POST', '/storage/v1/object/list')],
    ['delstuck', failing('DELETE', '/storage/v1/object')],
  ] as [string, Answer][]) {
    const { user } = await createAccount(name, { withAuthIdentity: true })
    await savePicture(user.id)
    const { token } = await sessionToken(user.email)
    await withFetch(answer, async () => {
      assertEquals((await callFunction('delete-account', { confirm: 'DELETE' }, token)).status, 200, name)
    })
    assertEquals((await admin.from('users').select('id').eq('id', user.id).maybeSingle()).data, null)
  }
})

Deno.test('every passkey and account function refuses anything but POST', async () => {
  const passkeys = ['passkey-login-options', 'passkey-login-verify', 'passkey-register-options', 'passkey-register-verify']
  for (const name of [...passkeys, 'link-account', 'delete-account']) {
    const res = await invoke(name, { method: 'GET' })
    assertEquals(res.status, 405, name)
    await res.body?.cancel()
  }
})

Deno.test('passkey-register-options refuses a login that has no account yet', async () => {
  const email = uniqueEmail('noaccount')
  await createAuthUser(email)
  const { token } = await sessionToken(email)
  assertEquals((await callFunction('passkey-register-options', {}, token)).status, 404)
})

Deno.test('passkey-login-verify and link-account refuse a request missing its fields', async () => {
  assertEquals((await callFunction('passkey-login-verify', {}, anonKey, testClient())).status, 400)
  const { user } = await createAccount('missing', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  assertEquals((await callFunction('link-account', {}, token)).status, 400)
})

Deno.test('delete-account answers a call with no Authorization header, or a body that is not JSON', async () => {
  const unsigned = await invoke('delete-account', { method: 'POST', body: JSON.stringify({ confirm: 'DELETE' }) })
  assertEquals(unsigned.status, 401)
  await unsigned.body?.cancel()
  const { user } = await createAccount('delnojson', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  const garbled = await invoke('delete-account', { method: 'POST', headers: { Authorization: `Bearer ${token}` }, body: '{' })
  assertEquals(garbled.status, 400)
  await garbled.body?.cancel()
})

Deno.test('delete-account keeps the account and says so when its row cannot be deleted', async () => {
  const { user } = await createAccount('delfail', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)

  await withFetch(failing('DELETE', '/rest/v1/users'), async () => {
    assertEquals((await callFunction('delete-account', { confirm: 'DELETE' }, token)).status, 500)
  })
  assertEquals((await admin.from('users').select('id').eq('id', user.id).maybeSingle()).data?.id, user.id)
})

Deno.test('delete-account still succeeds when a login left behind cannot be removed', async () => {
  const { user, authUserId } = await createAccount('delauth', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)

  await withFetch(failing('DELETE', '/auth/v1/admin/users/'), async () => {
    assertEquals((await callFunction('delete-account', { confirm: 'DELETE' }, token)).status, 200)
  })
  assertEquals((await admin.from('users').select('id').eq('id', user.id).maybeSingle()).data, null)
  created.authIds.push(authUserId!)
})

Deno.test('passkey-login-options says so when the open challenges cannot be counted', async () => {
  await withFetch(failing('HEAD', '/rest/v1/passkey_login_challenges'), async () => {
    assertEquals((await callFunction('passkey-login-options', {}, anonKey, testClient())).status, 500)
  })
})

Deno.test('passkey-login-verify refuses an assertion too malformed to check', async () => {
  const { user } = await createAccount('garbled', { withAuthIdentity: true })
  const authenticator = await SoftAuthenticator.create()
  await storePasskey(user.id, authenticator)

  const { challengeId, response } = await login(authenticator, user.id)
  response.response.authenticatorData = 'AA'
  assertEquals((await callFunction('passkey-login-verify', { challenge_id: challengeId, response })).status, 401)
})

Deno.test('passkey-login-verify says so when a session cannot be started or the login cannot be linked', async () => {
  const failures = [
    { answer: failing('POST', '/auth/v1/admin/generate_link'), status: 500 },
    { answer: failing('POST', '/auth/v1/verify'), status: 500 },
    { answer: failing('POST', '/rest/v1/user_auth_links'), status: 409 },
  ]
  for (const { answer, status } of failures) {
    const { user } = await createAccount('nosession', { withAuthIdentity: false })
    const authenticator = await SoftAuthenticator.create()
    await storePasskey(user.id, authenticator)
    const { challengeId, response } = await login(authenticator, user.id)

    await withFetch(answer, async () => {
      const result = await callFunction('passkey-login-verify', { challenge_id: challengeId, response })
      assertEquals(result.status, status)
      assertEquals(result.body.access_token, undefined)
    })
    const { data: listed } = await admin.auth.admin.listUsers({ perPage: 1000 })
    const identity = listed.users.find((candidate) => candidate.email === user.email)
    if (identity) created.authIds.push(identity.id)
  }
})

Deno.test('a second passkey excludes the first, and the same passkey twice is refused', async () => {
  const { user } = await createAccount('twice', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  const authenticator = await SoftAuthenticator.create()
  assertEquals((await registerPasskey(token, authenticator)).status, 200)

  const opts = await callFunction('passkey-register-options', {}, token)
  assertEquals(opts.body.options.excludeCredentials.map((credential: { id: string }) => credential.id), [authenticator.credentialIdB64])
  const again = await callFunction('passkey-register-verify', { response: await authenticator.register(opts.body.options) }, token)
  assertEquals(again.status, 409)
})

Deno.test('a passkey that names no transports is saved with none', async () => {
  const { user } = await createAccount('notransport', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  const authenticator = await SoftAuthenticator.create()
  const opts = await callFunction('passkey-register-options', {}, token)
  const registration: { response: { transports?: string[] } } = await authenticator.register(opts.body.options)
  delete registration.response.transports

  assertEquals((await callFunction('passkey-register-verify', { response: registration }, token)).status, 200)
  const { data } = await admin.from('webauthn_credentials').select('transports').eq('credential_id', authenticator.credentialIdB64).single()
  assertEquals(data?.transports, [])
})

Deno.test('passkey-register-verify says so when the passkey cannot be saved', async () => {
  const { user } = await createAccount('nosave', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)

  await withFetch(failing('POST', '/rest/v1/webauthn_credentials'), async () => {
    assertEquals((await registerPasskey(token, await SoftAuthenticator.create())).status, 500)
  })
})

/** Answers GET /auth/v1/user for each token with that login, as GoTrue would, but without the provider it signed in with. */
async function withoutProviders(tokens: string[], run: () => Promise<void>) {
  const users = new Map<string, unknown>()
  for (const token of tokens) {
    const { data } = await admin.auth.getUser(token)
    users.set(`Bearer ${token}`, { ...data.user, app_metadata: {} })
  }
  const answer = (request: Request) => {
    const user = users.get(request.headers.get('authorization') ?? '')
    return request.method === 'GET' && new URL(request.url).pathname === '/auth/v1/user' && user ? Response.json(user) : undefined
  }
  await withFetch(answer, run)
}

Deno.test('link-account says so when the second sign-in has no account', async () => {
  const lonely = uniqueEmail('lonely')
  await createAuthUser(lonely)
  const secondary = await sessionToken(lonely)
  const relay = uniqueEmail('relay')
  await createAuthUser(relay)
  const primary = await sessionToken(relay)

  assertEquals((await callFunction('link-account', { secondary_access_token: secondary.token }, primary.token)).status, 404)
})

Deno.test('link-account names a login that says nothing of its provider email or unknown, and says so when it cannot link', async () => {
  const { user } = await createAccount('noprovider', { withAuthIdentity: true })
  const secondary = await sessionToken(user.email)
  const relay = uniqueEmail('relay')
  await createAuthUser(relay)
  const primary = await sessionToken(relay)

  await withFetch(failing('POST', '/rest/v1/user_auth_links'), async () => {
    const failed = await callFunction('link-account', { secondary_access_token: secondary.token }, primary.token)
    assertEquals(failed.status, 500)
  })
  await withoutProviders([primary.token, secondary.token], async () => {
    const linked = await callFunction('link-account', { secondary_access_token: secondary.token }, primary.token)
    assertEquals(linked.status, 200)
  })
  const { data: link } = await admin.from('user_auth_links').select('provider').eq('auth_user_id', primary.authUserId).single()
  assertEquals(link?.provider, 'unknown')
})

Deno.test('passkey-login-verify refuses a passkey it has never seen, and one whose account cannot be read', async () => {
  const stranger = await SoftAuthenticator.create()
  const unknown = await login(stranger, crypto.randomUUID())
  assertEquals((await callFunction('passkey-login-verify', { challenge_id: unknown.challengeId, response: unknown.response })).status, 401)

  const { user } = await createAccount('unreadable', { withAuthIdentity: true })
  const authenticator = await SoftAuthenticator.create()
  await storePasskey(user.id, authenticator)
  const { challengeId, response } = await login(authenticator, user.id)
  await withFetch(failing('GET', '/rest/v1/users'), async () => {
    assertEquals((await callFunction('passkey-login-verify', { challenge_id: challengeId, response })).status, 404)
  })
})

Deno.test('passkey-login-verify tells a login already taken by its wording from one that failed', async () => {
  const taken: Answer = (request) =>
    request.method === 'POST' && new URL(request.url).pathname === '/auth/v1/admin/users'
      ? Response.json({ code: 422, error_code: 'conflict', msg: 'A user with this email address has already been registered' }, { status: 422 })
      : undefined
  const cases = [{ answer: taken, status: 409 }, { answer: failing('POST', '/auth/v1/admin/users'), status: 500 }]
  for (const { answer, status } of cases) {
    const { user } = await createAccount('creating', { withAuthIdentity: false })
    const authenticator = await SoftAuthenticator.create()
    await storePasskey(user.id, authenticator)
    const { challengeId, response } = await login(authenticator, user.id)
    await withFetch(answer, async () => {
      assertEquals((await callFunction('passkey-login-verify', { challenge_id: challengeId, response })).status, status)
    })
  }
})

Deno.test('passkey-login-verify finds the login from the account itself when its links cannot be read', async () => {
  const { user } = await createAccount('legacy', { withAuthIdentity: true })
  const authenticator = await SoftAuthenticator.create()
  await storePasskey(user.id, authenticator)
  const { challengeId, response } = await login(authenticator, user.id)

  // Only the first read fails, the one that looks for the account's logins; linking afterwards reads them again.
  const fail = failing('GET', '/rest/v1/user_auth_links')
  let failed = false
  const once: Answer = (request) => {
    const answer = failed ? undefined : fail(request)
    failed ||= answer !== undefined
    return answer
  }
  await withFetch(once, async () => {
    assertEquals((await callFunction('passkey-login-verify', { challenge_id: challengeId, response })).status, 200)
  })
})

Deno.test('passkey-login-options counts a caller with no address as one, says so when a challenge cannot be saved, and stops at the cap', async () => {
  assertEquals((await callFunction('passkey-login-options', {}, anonKey)).status, 200)
  await withFetch(failing('POST', '/rest/v1/passkey_login_challenges'), async () => {
    assertEquals((await callFunction('passkey-login-options', {}, anonKey, testClient())).status, 500)
  })

  const expires = new Date(Date.now() + 60_000).toISOString()
  const crowd = Array.from({ length: 5000 }, (_, index) => ({ challenge: `crowd-${index}`, client_key: `crowd-${index}`, expires_at: expires }))
  const { error } = await admin.from('passkey_login_challenges').insert(crowd)
  assert(!error, error?.message)
  try {
    assertEquals((await callFunction('passkey-login-options', {}, anonKey, testClient())).status, 429)
  } finally {
    await admin.from('passkey_login_challenges').delete().not('id', 'is', null)
  }
})

Deno.test('passkey registration offers no exclusions when the saved passkeys cannot be read', async () => {
  const { user } = await createAccount('noread', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  await registerPasskey(token, await SoftAuthenticator.create())

  await withFetch(failing('GET', '/rest/v1/webauthn_credentials'), async () => {
    const opts = await callFunction('passkey-register-options', {}, token)
    assertEquals(opts.status, 200)
    assertEquals(opts.body.options.excludeCredentials, [])
  })
})

Deno.test('passkey-register-verify refuses a login without an account, a response that is not an object, and a forged attestation', async () => {
  const email = uniqueEmail('noaccountyet')
  await createAuthUser(email)
  const stranger = await sessionToken(email)
  const authenticator = await SoftAuthenticator.create()
  const unaccounted = await callFunction('passkey-register-verify', { response: await authenticator.register({ challenge: 'bm9wZQ' }) }, stranger.token)
  assertEquals(unaccounted.status, 404)

  const { user } = await createAccount('forged', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  assertEquals((await callFunction('passkey-register-verify', { response: 'nope' }, token)).status, 400)

  const opts = await callFunction('passkey-register-options', {}, token)
  const forged = await callFunction('passkey-register-verify', { response: await authenticator.register(opts.body.options, true) }, token)
  assertEquals(forged.status, 400)
  const { count } = await admin.from('webauthn_credentials').select('id', { count: 'exact', head: true }).eq('user_id', user.id)
  assertEquals(count, 0)
})

Deno.test('passkey-register-verify treats a challenge that cannot be read as expired', async () => {
  const { user } = await createAccount('nochallenge', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  const authenticator = await SoftAuthenticator.create()
  const opts = await callFunction('passkey-register-options', {}, token)

  await withFetch(failing('DELETE', '/rest/v1/webauthn_challenges'), async () => {
    const res = await callFunction('passkey-register-verify', { response: await authenticator.register(opts.body.options) }, token)
    assertEquals(res.status, 400)
  })
})

Deno.test('delete-account deletes nothing when the account itself cannot be read', async () => {
  const { user, authUserId } = await createAccount('delread', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)

  await withFetch(failing('GET', '/rest/v1/'), async () => {
    assertEquals((await callFunction('delete-account', { confirm: 'DELETE' }, token)).status, 500)
  })
  assertEquals((await admin.from('users').select('id').eq('id', user.id).single()).data?.id, user.id)
  assertEquals((await admin.auth.admin.getUserById(authUserId!)).data.user?.id, authUserId)
})

Deno.test('delete-account deletes nothing when an account cannot be looked for by email', async () => {
  const email = uniqueEmail('delclaim')
  const authUserId = await createAuthUser(email)
  const { token } = await sessionToken(email)
  await withFetch(failing('POST', '/rest/v1/rpc/claim_account_by_email'), async () => {
    assertEquals((await callFunction('delete-account', { confirm: 'DELETE' }, token)).status, 500)
  })
  assertEquals((await admin.auth.admin.getUserById(authUserId)).data.user?.id, authUserId)
})

Deno.test('delete-account still deletes the account and its own login when its other links cannot be read', async () => {
  const { user, authUserId } = await createAccount('dellinks', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)

  await withFetch(failing('GET', '/rest/v1/user_auth_links'), async () => {
    assertEquals((await callFunction('delete-account', { confirm: 'DELETE' }, token)).status, 200)
  })
  assertEquals((await admin.from('users').select('id').eq('id', user.id).maybeSingle()).data, null)
  assertEquals((await admin.auth.admin.getUserById(authUserId!)).data.user, null)
})

Deno.test('a passkey account made without an email, or whose email cannot be read, is not given a new login', async () => {
  const { user } = await createAccount('noemail', { withAuthIdentity: false })
  const authenticator = await SoftAuthenticator.create()
  await storePasskey(user.id, authenticator)
  for (const answer of [() => Response.json(null), () => Response.json({ code: 'XX000', message: 'Injected failure' }, { status: 500 })]) {
    const { challengeId, response } = await login(authenticator, user.id)
    await withFetch((request) => new URL(request.url).pathname.endsWith('/rpc/email_for_account') ? answer() : undefined, async () => {
      const result = await callFunction('passkey-login-verify', { challenge_id: challengeId, response })
      assertEquals(result.status, 500)
      assertEquals(result.body.access_token, undefined)
    })
  }
})

Deno.test('link-account joins nothing when accounts cannot be looked up by email', async () => {
  const relay = uniqueEmail('relay')
  const unknown = uniqueEmail('unknown')
  await createAuthUser(relay)
  await createAuthUser(unknown)
  const primary = await sessionToken(relay)
  const secondary = await sessionToken(unknown)
  await withFetch(failing('POST', '/rest/v1/rpc/account_for_email'), async () => {
    assertEquals((await callFunction('link-account', { secondary_access_token: secondary.token }, primary.token)).status, 500)
  })
})

Deno.test('a JSON body that is not an object names nothing', async () => {
  const { user } = await createAccount('notobject', { withAuthIdentity: true })
  const { token } = await sessionToken(user.email)
  const res = await invoke('delete-account', { method: 'POST', headers: { Authorization: `Bearer ${token}` }, body: '5' })
  assertEquals(res.status, 400)
  await res.body?.cancel()
})

Deno.test('cleanup', async () => {
  await admin.from('users').delete().in('id', created.userIds)
  for (const id of created.authIds) await admin.auth.admin.deleteUser(id)
})
