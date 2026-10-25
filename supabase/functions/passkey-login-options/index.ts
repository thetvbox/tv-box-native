// Issues a discoverable-credential (usernameless) passkey sign-in challenge for the native app.

import { generateAuthenticationOptions } from 'npm:@simplewebauthn/server@14'
import { jsonResponse, RP_ID, serviceClient, storeLoginChallenge } from '../_shared/native.ts'

Deno.serve(async (req) => {
  if (req.method !== 'POST') return jsonResponse({ error: 'Method not allowed' }, 405)

  const options = await generateAuthenticationOptions({
    rpID: RP_ID,
    allowCredentials: [],
    userVerification: 'preferred',
  })

  const challengeId = await storeLoginChallenge(serviceClient(), options.challenge)
  if (!challengeId) return jsonResponse({ error: 'Could not start passkey sign-in. Try again.' }, 500)

  return jsonResponse({ options, challenge_id: challengeId }, 200)
})
