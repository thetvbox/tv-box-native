// Stands in for Apple's push servers with a fresh signing key, so functions push without real APNs keys.

import { type Answer, withFetch } from './fetch_stub.ts'

export async function signingKey() {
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

/** Sets throwaway APNs keys and answers every push to Apple, recording each one, for the length of the run. */
export async function withApple(answer: (token: string) => Response, run: (pushes: Request[]) => Promise<void>) {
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
