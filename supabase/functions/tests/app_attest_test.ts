import 'reflect-metadata'
import { assert, assertEquals } from '@std/assert'
import { BasicConstraintsExtension, Extension, X509Certificate, X509CertificateGenerator } from '@peculiar/x509'
import { isoCBOR } from '@simplewebauthn/server/helpers'
import { APPLE_ROOT, expected, isGenuineApp } from '../_shared/genuine_app.ts'
import { concatBytes, sha256 } from '../_shared/bytes.ts'
import { appleSample } from './apple_sample.ts'
import { admin, sessionToken } from './clients.ts'
import { failing, withFetch } from './fetch_stub.ts'
import { invoke } from './invoke.ts'

const ours = { ...expected }
const text = (value: string) => new TextEncoder().encode(value)
const base64 = (bytes: Uint8Array) => btoa(String.fromCharCode(...bytes))
const algorithm = { name: 'ECDSA', namedCurve: 'P-256', hash: 'SHA-256' }
const newKeys = () => crypto.subtle.generateKey(algorithm, true, ['sign', 'verify'])
const notBefore = new Date(Date.now() - 60_000)
const notAfter = new Date(Date.now() + 60_000)

const rootKeys = await newKeys()
const issuerKeys = await newKeys()
const root = await X509CertificateGenerator.createSelfSigned({
  name: 'CN=Test Root',
  keys: rootKeys,
  signingAlgorithm: algorithm,
  notBefore,
  notAfter,
  extensions: [new BasicConstraintsExtension(true)],
})

function issue(subject: string, publicKey: CryptoKey, issuer: string, signingKey: CryptoKey, extensions: Extension[]) {
  return X509CertificateGenerator.create({
    subject: `CN=${subject}`,
    issuer: `CN=${issuer}`,
    publicKey,
    signingKey,
    signingAlgorithm: algorithm,
    notBefore,
    notAfter,
    extensions,
  })
}

type Changes = Partial<{
  appID: string
  counter: number
  environment: string
  category: number | null
  extras: boolean
  issuerIsCA: boolean
  signer: CryptoKey
  format: string
  chain: 'short'
  noNonce: boolean
  credential: Uint8Array
}>

/** A statement as Apple writes one, signed by the test's own root, with whatever is changed. */
async function statement(hash: Uint8Array, changes: Changes = {}): Promise<{ statement: string; keyID: string }> {
  const keys = await newKeys()
  const point = new Uint8Array(await crypto.subtle.exportKey('raw', keys.publicKey))
  const keyID = await sha256(point)
  const counter = new Uint8Array(4)
  new DataView(counter.buffer).setUint32(0, changes.counter ?? 0)
  const environment = new Uint8Array(16)
  environment.set(text(changes.environment ?? 'appattest'))
  const cose = isoCBOR.encode(
    new Map<number, number | Uint8Array>([[1, 2], [3, -7], [-1, 1], [-2, point.slice(1, 33)], [-3, point.slice(33)]]) as never,
  )
  const extras = new Map<string, string | Uint8Array>([['apple_bundle_version_01', '1']])
  if (changes.category !== null) extras.set('apple_validation_category_01', new Uint8Array([changes.category ?? 4, 0, 0, 0]))
  const authData = concatBytes(
    await sha256(text(changes.appID ?? ours.appID)),
    new Uint8Array([0x40]),
    counter,
    environment,
    new Uint8Array([0, 32]),
    changes.credential ?? keyID,
    cose,
    changes.extras === false ? new Uint8Array() : isoCBOR.encode(extras as never),
  )
  const nonce = await sha256(concatBytes(authData, hash))
  const marks = changes.noNonce ? [] : [
    new Extension('1.2.840.113635.100.8.2', false, concatBytes(new Uint8Array([0x30, 0x24, 0xa1, 0x22, 0x04, 0x20]), nonce)),
  ]
  const issuer = await issue('Issuer', issuerKeys.publicKey, 'Test Root', changes.signer ?? rootKeys.privateKey, [
    new BasicConstraintsExtension(changes.issuerIsCA ?? true),
  ])
  const leaf = await issue('Leaf', keys.publicKey, 'Issuer', issuerKeys.privateKey, marks)
  const der = (certificate: X509Certificate) => new Uint8Array(certificate.rawData)
  const x5c = changes.chain === 'short' ? [der(leaf)] : [der(leaf), der(issuer)]
  const whole = new Map<string, unknown>([['fmt', changes.format ?? 'apple-appattest'], ['attStmt', new Map([['x5c', x5c]])], [
    'authData',
    authData,
  ]])
  return { statement: base64(isoCBOR.encode(whole as never)), keyID: base64(keyID) }
}

async function trustingTheTest(run: () => Promise<void>) {
  expected.root = root.toString('pem')
  try {
    await run()
  } finally {
    Object.assign(expected, ours)
  }
}

Deno.test("Apple's own sample passes, on its day, for its app, and for nothing else", async () => {
  const hash = text(appleSample.challenge)
  const check = (keyID = appleSample.keyID, over = hash) => isGenuineApp(appleSample.statement, keyID, over)
  assertEquals(expected.root, APPLE_ROOT)
  try {
    assertEquals(await check(), false)
    expected.now = () => appleSample.day
    assertEquals(await check(), false)
    expected.appID = appleSample.appID
    assertEquals(await check(), false)
    expected.categories = [appleSample.category]
    assertEquals(await check(), true)
    assertEquals(await check(appleSample.keyID, text('another challenge')), false)
    assertEquals(await check(base64(new Uint8Array(32))), false)
    expected.root = root.toString('pem')
    assertEquals(await check(), false)
  } finally {
    Object.assign(expected, ours)
  }
})

Deno.test("Apple's signatures are checked without Web Crypto, which can't do it on Supabase's servers", async () => {
  const web = crypto.subtle.verify
  crypto.subtle.verify = () => Promise.reject(new Error('Not implemented'))
  Object.assign(expected, { appID: appleSample.appID, categories: [appleSample.category], now: () => appleSample.day })
  try {
    assertEquals(await isGenuineApp(appleSample.statement, appleSample.keyID, text(appleSample.challenge)), true)
  } finally {
    crypto.subtle.verify = web
    Object.assign(expected, ours)
  }
})

Deno.test('a statement from the released app passes, and one with anything wrong in it does not', async () => {
  const hash = await sha256(text('challenge'))
  const passes = async (changes?: Changes) => {
    const made = await statement(hash, changes)
    return await isGenuineApp(made.statement, made.keyID, hash)
  }
  await trustingTheTest(async () => {
    assertEquals(await passes(), true)
    assertEquals(await passes({ category: 2 }), true)
    assertEquals(await passes({ category: null }), true)
    assertEquals(await passes({ extras: false }), true)
    const wrong: Changes[] = [
      { appID: 'YN93575Y2Z.com.someone.else' },
      { counter: 1 },
      { environment: 'appattestdevelop' },
      { category: 3 },
      { issuerIsCA: false },
      { signer: issuerKeys.privateKey },
      { format: 'packed' },
      { chain: 'short' },
      { noNonce: true },
      { credential: new Uint8Array(32) },
    ]
    for (const changes of wrong) assertEquals(await passes(changes), false, JSON.stringify(Object.keys(changes)))
  })
  assertEquals(await passes(), false, 'only Apple is trusted outside the test')
  assertEquals(await isGenuineApp('not base64!', 'x', hash), false)
  assertEquals(await isGenuineApp('A'.repeat(30_001), 'x', hash), false)
})

async function call(body: unknown, token = 'nobody') {
  const res = await invoke('app-attest', { method: 'POST', headers: { Authorization: `Bearer ${token}` }, body: JSON.stringify(body) })
  return { status: res.status, body: await res.json() }
}

async function newLogin(label: string) {
  const email = `attest-${label}-${crypto.randomUUID().slice(0, 8)}@test.dev`
  await admin.auth.admin.createUser({ email, email_confirm: true })
  return await sessionToken(email)
}

Deno.test('a sign-in proves itself once, with a fresh key and a fresh challenge', async () => {
  const one = await newLogin('one')
  const two = await newLogin('two')
  assertEquals((await call({ action: 'start' })).status, 401)
  assertEquals((await call({ action: 'other' }, one.token)).status, 400)
  assertEquals((await call({ action: 'finish', key_id: 'k' }, one.token)).status, 400)
  assertEquals((await call({ action: 'finish', key_id: 'k', statement: 's' }, one.token)).status, 400, 'nothing was started')

  await trustingTheTest(async () => {
    const answer = async (token: string) => {
      const { body } = await call({ action: 'start' }, token)
      assert(body.challenge.length > 40)
      return await statement(await sha256(text(body.challenge)))
    }
    const stale = await answer(one.token)
    await answer(one.token)
    assertEquals((await call({ action: 'finish', key_id: stale.keyID, statement: stale.statement }, one.token)).status, 403)
    const made = await answer(one.token)
    assertEquals(await call({ action: 'finish', key_id: made.keyID, statement: made.statement }, one.token), {
      status: 200,
      body: { confirmed: true },
    })
    assertEquals(await call({ action: 'start' }, one.token), { status: 200, body: { confirmed: true } })

    const other = await answer(two.token)
    await admin.from('app_checks').delete().eq('auth_user_id', one.authUserId)
    await admin.from('app_checks').insert({ auth_user_id: one.authUserId, key_id: other.keyID })
    assertEquals(
      (await call({ action: 'finish', key_id: other.keyID, statement: other.statement }, two.token)).status,
      409,
      'the key is taken',
    )
  })
  await admin.auth.admin.deleteUser(one.authUserId)
  await admin.auth.admin.deleteUser(two.authUserId)
})

Deno.test('checks have a daily limit, and nothing passes when the database fails', async () => {
  const { token, authUserId } = await newLogin('limit')
  for (const [method, path] of [['GET', '/rest/v1/app_checks'], ['POST', '/rest/v1/rpc/start_app_check']]) {
    await withFetch(failing(method, path), async () => assertEquals((await call({ action: 'start' }, token)).status, 500))
  }
  await withFetch(failing('POST', '/rest/v1/rpc/take_app_check'), async () => {
    assertEquals((await call({ action: 'finish', key_id: 'k', statement: 's' }, token)).status, 500)
  })
  let status = 200
  for (let tries = 0; status === 200 && tries < 25; tries++) status = (await call({ action: 'start' }, token)).status
  assertEquals(status, 429)
  await admin.auth.admin.deleteUser(authUserId)
})
