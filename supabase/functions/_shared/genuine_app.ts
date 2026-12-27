// Checks Apple's App Attest statements, which only the real app on a real Apple device can get. The steps are Apple's own.

import { Buffer } from 'node:buffer'
import { createPublicKey, verify } from 'node:crypto'
import 'reflect-metadata'
import { BasicConstraintsExtension, X509Certificate } from '@peculiar/x509'
import { isoCBOR } from '@simplewebauthn/server/helpers'
import { base64ToBytes, concatBytes, sameBytes, sha256 } from './bytes.ts'

/** Apple's App Attestation Root CA, from apple.com/certificateauthority/private. */
export const APPLE_ROOT = `-----BEGIN CERTIFICATE-----
MIICITCCAaegAwIBAgIQC/O+DvHN0uD7jG5yH2IXmDAKBggqhkjOPQQDAzBSMSYw
JAYDVQQDDB1BcHBsZSBBcHAgQXR0ZXN0YXRpb24gUm9vdCBDQTETMBEGA1UECgwK
QXBwbGUgSW5jLjETMBEGA1UECAwKQ2FsaWZvcm5pYTAeFw0yMDAzMTgxODMyNTNa
Fw00NTAzMTUwMDAwMDBaMFIxJjAkBgNVBAMMHUFwcGxlIEFwcCBBdHRlc3RhdGlv
biBSb290IENBMRMwEQYDVQQKDApBcHBsZSBJbmMuMRMwEQYDVQQIDApDYWxpZm9y
bmlhMHYwEAYHKoZIzj0CAQYFK4EEACIDYgAERTHhmLW07ATaFQIEVwTtT4dyctdh
NbJhFs/Ii2FdCgAHGbpphY3+d8qjuDngIN3WVhQUBHAoMeQ/cLiP1sOUtgjqK9au
Yen1mMEvRq9Sk3Jm5X8U62H+xTD3FE9TgS41o0IwQDAPBgNVHRMBAf8EBTADAQH/
MB0GA1UdDgQWBBSskRBTM72+aEH/pwyp5frq5eWKoTAOBgNVHQ8BAf8EBAMCAQYw
CgYIKoZIzj0EAwMDaAAwZQIwQgFGnByvsiVbpTKwSga0kP0e8EeDS4+sQmTvb7vn
53O5+FRXgeLhpJ06ysC5PrOyAjEAp5U4xDgEgllF7En3VcE3iexZZtKeYnpqtijV
oyFraWVIyd/dganmrduC1bmTBGwD
-----END CERTIFICATE-----`

/** The team and the app whose statements count. */
const APP_ID = 'YN93575Y2Z.com.thetvbox.ios'
/** How Apple marks an app that came from TestFlight or the App Store. */
const RELEASED = [2, 4]
const NONCE_EXTENSION = '1.2.840.113635.100.8.2'
/** The DER in front of the one 32-byte value the nonce extension holds. */
const NONCE_PREFIX = new Uint8Array([0x30, 0x24, 0xa1, 0x22, 0x04, 0x20])
/** How Apple marks a key made by a released app; one run from Xcode is marked "appattestdevelop". */
const RELEASED_KEY = concatBytes(new TextEncoder().encode('appattest'), new Uint8Array(7))
/** An uncompressed P-256 public key: one byte for its form, then its two coordinates. */
const PUBLIC_KEY_LENGTH = 65
const MAX_STATEMENT_LENGTH = 30_000
/** Where each detail starts in a statement's details, after the hash of the app's name. */
const AT = { counter: 33, environment: 37, keyLength: 53, key: 55 } as const
const HASH_LENGTH = 32

/** What a statement must be about; the tests stand in for Apple with a root of their own. */
export const expected = { root: APPLE_ROOT, appID: APP_ID, categories: RELEASED, now: () => new Date() }

type Statement = { fmt?: unknown; attStmt: Map<string, unknown>; authData: Uint8Array<ArrayBuffer> }

/** Whether a statement, as base64, proves the real app made this key on a real device over this hash. */
export async function isGenuineApp(statement: string, keyID: string, clientDataHash: Uint8Array): Promise<boolean> {
  if (statement.length > MAX_STATEMENT_LENGTH) return false
  try {
    const { fmt, attStmt, authData } = decode(base64ToBytes(statement))
    if (fmt !== 'apple-appattest') return refused('format')
    const leaf = certifiedByApple(attStmt.get('x5c') as Uint8Array<ArrayBuffer>[])
    if (!leaf) return refused('certificates')
    const key = base64ToBytes(keyID)
    if (!(await answers(leaf, authData, clientDataHash))) return refused('challenge')
    if (!(await holds(leaf, key))) return refused('key')
    return (await isOurs(authData, key)) || refused('app')
  } catch (error) {
    console.error('An app statement could not be read', error)
    return false
  }
}

/** Notes which check failed, since a real device's statement can't be tried out anywhere else. */
function refused(check: string): boolean {
  console.error(`An app statement was refused for its ${check}`)
  return false
}

function decode(bytes: Uint8Array<ArrayBuffer>): Statement {
  const statement = isoCBOR.decodeFirst<Map<string, unknown>>(bytes)
  return {
    fmt: statement.get('fmt'),
    attStmt: statement.get('attStmt') as Map<string, unknown>,
    authData: new Uint8Array(statement.get('authData') as Uint8Array<ArrayBuffer>),
  }
}

/** The key's certificate, when Apple's intermediate signed it and Apple's root signed that, all in date. */
function certifiedByApple(x5c: Uint8Array<ArrayBuffer>[]): X509Certificate | null {
  if (x5c.length !== 2) return null
  const [leaf, issuer] = x5c.map((der) => new X509Certificate(new Uint8Array(der)))
  const signed = isSigned(leaf, issuer) && isSigned(issuer, new X509Certificate(expected.root))
  return signed && issuer.getExtension(BasicConstraintsExtension)?.ca === true ? leaf : null
}

/** Whether one certificate signed another that's in date. Web Crypto can't check Apple's pairing of P-384 with SHA-256 where this runs. */
function isSigned(certificate: X509Certificate, issuer: X509Certificate): boolean {
  const now = expected.now()
  if (now < certificate.notBefore || now > certificate.notAfter) return false
  const key = createPublicKey({ key: Buffer.from(issuer.publicKey.rawData), format: 'der', type: 'spki' })
  const hash = certificate.signatureAlgorithm.hash.name.replace('-', '').toLowerCase()
  return verify(hash, Buffer.from(certificate['tbs']), key, Buffer.from(certificate.signature))
}

/** Whether the certificate was made for these details and this hash, and no others. */
async function answers(leaf: X509Certificate, authData: Uint8Array<ArrayBuffer>, clientDataHash: Uint8Array): Promise<boolean> {
  const nonce = await sha256(concatBytes(authData, clientDataHash))
  const extension = leaf.getExtension(NONCE_EXTENSION)
  return extension !== null && sameBytes(new Uint8Array(extension.value), concatBytes(NONCE_PREFIX, nonce))
}

/** Whether the certificate is this key's own. */
async function holds(leaf: X509Certificate, key: Uint8Array): Promise<boolean> {
  return sameBytes(await sha256(new Uint8Array(leaf.publicKey.rawData).slice(-PUBLIC_KEY_LENGTH)), key)
}

/** Whether the details name this app, a new key, and a copy from TestFlight or the App Store. */
async function isOurs(authData: Uint8Array<ArrayBuffer>, key: Uint8Array): Promise<boolean> {
  const view = new DataView(authData.buffer)
  const keyEnd = AT.key + view.getUint16(AT.keyLength)
  return (
    sameBytes(authData.slice(0, HASH_LENGTH), await sha256(new TextEncoder().encode(expected.appID))) &&
    view.getUint32(AT.counter) === 0 &&
    sameBytes(authData.slice(AT.environment, AT.keyLength), RELEASED_KEY) &&
    sameBytes(authData.slice(AT.key, keyEnd), key) &&
    isReleased(authData.slice(keyEnd))
  )
}

/** Whether the app came from TestFlight or the App Store, where iOS says; older versions of iOS leave it out. */
function isReleased(keyAndExtras: Uint8Array<ArrayBuffer>): boolean {
  const publicKeyLength = isoCBOR.encode(isoCBOR.decodeFirst<Map<number, unknown>>(keyAndExtras) as never).length
  const rest = keyAndExtras.slice(publicKeyLength)
  if (rest.length === 0) return true
  const category = isoCBOR.decodeFirst<Map<string, unknown>>(rest).get('apple_validation_category_01')
  if (category === undefined) return true
  const bytes = new Uint8Array(category as Uint8Array<ArrayBuffer>)
  return expected.categories.includes(new DataView(bytes.buffer).getUint32(0, true))
}
