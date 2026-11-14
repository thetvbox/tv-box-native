// Issues a passkey-registration challenge for the signed-in user. Multiple passkeys per account are allowed.

import { generateRegistrationOptions } from 'npm:@simplewebauthn/server@14'
import {
  jsonResponse,
  RP_ID,
  RP_NAME,
  servePost,
  signedInMember,
  storeRegistrationChallenge,
  uuidToBytes,
} from '../_shared/native.ts'

servePost(async (req) => {
  const caller = await signedInMember(req, 'Sign in to add a passkey.')
  if (caller instanceof Response) return caller
  const { admin, authUser, user } = caller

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
