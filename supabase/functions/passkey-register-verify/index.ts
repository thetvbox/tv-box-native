// Verifies a passkey-registration response for the signed-in user and stores the credential.

import { verifyRegistrationResponse } from '@simplewebauthn/server'
import { signedInMember } from '../_shared/accounts.ts'
import { bytesToBase64Url } from '../_shared/bytes.ts'
import { jsonResponse, readJson, servePost } from '../_shared/http.ts'
import { consumeRegistrationChallenge, RP_ID, RP_ORIGIN } from '../_shared/passkeys.ts'

const REGISTRATION_FAILED = 'Could not verify the passkey. Try again.'

servePost(async (req) => {
  const caller = await signedInMember(req, 'Sign in to add a passkey.')
  if (caller instanceof Response) return caller
  const { admin, user } = caller

  if (!user) return jsonResponse({ error: 'Finish creating your account first.' }, 404)

  const body = await readJson(req)
  const response = body?.response
  if (!response || typeof response !== 'object') return jsonResponse({ error: 'response is required' }, 400)

  const challenge = await consumeRegistrationChallenge(admin, user.id)
  if (!challenge) return jsonResponse({ error: 'Registration session expired. Try again.' }, 400)

  let verification
  try {
    verification = await verifyRegistrationResponse({
      // deno-lint-ignore no-explicit-any
      response: response as any,
      expectedChallenge: challenge,
      expectedOrigin: RP_ORIGIN,
      expectedRPID: RP_ID,
    })
  } catch (err) {
    console.error('Registration verification threw', err)
    return jsonResponse({ error: REGISTRATION_FAILED }, 400)
  }
  // The library adds registrationInfo only to a verified registration.
  if (!verification.registrationInfo) return jsonResponse({ error: REGISTRATION_FAILED }, 400)

  const { aaguid, credential, credentialDeviceType, credentialBackedUp } = verification.registrationInfo
  const { error } = await admin.from('webauthn_credentials').insert({
    user_id: user.id,
    credential_id: credential.id,
    public_key: bytesToBase64Url(credential.publicKey),
    counter: credential.counter,
    device_type: credentialDeviceType,
    backed_up: credentialBackedUp,
    transports: credential.transports ?? [],
    // Says which password manager keeps it, for the member's own list of passkeys.
    aaguid,
  })
  if (error) {
    if (error.code === '23505') return jsonResponse({ error: 'This passkey is already registered.' }, 409)
    console.error('Credential insert failed', error)
    return jsonResponse({ error: 'Failed to save the passkey. Try again.' }, 500)
  }

  return jsonResponse({ ok: true }, 200)
})
