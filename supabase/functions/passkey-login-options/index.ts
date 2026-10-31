// Issues a discoverable-credential (usernameless) passkey sign-in challenge for the native app.

import { generateAuthenticationOptions } from 'npm:@simplewebauthn/server@14'
import { clientKey, jsonResponse, RP_ID, serviceClient, storeLoginChallenge } from '../_shared/native.ts'

Deno.serve(async (req) => {
  if (req.method !== 'POST') return jsonResponse({ error: 'Method not allowed' }, 405)

  const options = await generateAuthenticationOptions({
    rpID: RP_ID,
    allowCredentials: [],
    userVerification: 'preferred',
  })

  const stored = await storeLoginChallenge(serviceClient(), options.challenge, await clientKey(req))
  if (stored === 'limited') return jsonResponse({ error: 'Too many sign-in attempts. Wait a few minutes and try again.' }, 429)
  if (stored === 'failed') return jsonResponse({ error: 'Could not start passkey sign-in. Try again.' }, 500)

  return jsonResponse({ options, challenge_id: stored.id }, 200)
})
