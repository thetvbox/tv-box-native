// Issues a discoverable-credential (usernameless) passkey sign-in challenge for the native app.

import { generateAuthenticationOptions } from '@simplewebauthn/server'
import { serviceClient } from '../_shared/clients.ts'
import { jsonResponse, servePost } from '../_shared/http.ts'
import { clientKey, RP_ID, storeLoginChallenge } from '../_shared/passkeys.ts'

servePost(async (req) => {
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
