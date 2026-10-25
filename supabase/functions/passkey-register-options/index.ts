// Issues a passkey-registration challenge for the signed-in user. Multiple passkeys per account are allowed.

import { generateRegistrationOptions } from 'npm:@simplewebauthn/server@14'
import {
  appUserForAuthUser,
  authUserFromToken,
  bearerToken,
  jsonResponse,
  RP_ID,
  RP_NAME,
  serviceClient,
  storeRegistrationChallenge,
  uuidToBytes,
} from '../_shared/native.ts'

Deno.serve(async (req) => {
  if (req.method !== 'POST') return jsonResponse({ error: 'Method not allowed' }, 405)

  const admin = serviceClient()
  const authUser = await authUserFromToken(admin, bearerToken(req))
  if (!authUser) return jsonResponse({ error: 'Sign in to add a passkey.' }, 401)

  const user = await appUserForAuthUser(admin, authUser.id)
  if (!user) return jsonResponse({ error: 'Finish creating your account first.' }, 404)

  const { data: existing } = await admin.from('webauthn_credentials').select('credential_id, transports').eq('user_id', user.id)

  const options = await generateRegistrationOptions({
    rpName: RP_NAME,
    rpID: RP_ID,
    userName: user.username,
    userID: uuidToBytes(user.id),
    userDisplayName: user.username,
    attestationType: 'none',
    excludeCredentials: (existing ?? []).map((row) => ({ id: row.credential_id, transports: row.transports ?? undefined })),
    // Discoverable credentials are required for usernameless native sign-in.
    authenticatorSelection: { residentKey: 'required', userVerification: 'preferred' },
  })

  await storeRegistrationChallenge(admin, user.id, options.challenge)

  return jsonResponse({ options }, 200)
})
