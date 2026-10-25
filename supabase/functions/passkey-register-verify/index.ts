// Verifies a passkey-registration response for the signed-in user and stores the credential.

import { verifyRegistrationResponse } from 'npm:@simplewebauthn/server@14'
import {
  appUserForAuthUser,
  authUserFromToken,
  bearerToken,
  bytesToBase64Url,
  consumeRegistrationChallenge,
  jsonResponse,
  readJson,
  RP_ID,
  RP_ORIGIN,
  serviceClient,
} from '../_shared/native.ts'

const REGISTRATION_FAILED = 'Could not verify the passkey. Try again.'

Deno.serve(async (req) => {
  if (req.method !== 'POST') return jsonResponse({ error: 'Method not allowed' }, 405)

  const admin = serviceClient()
  const authUser = await authUserFromToken(admin, bearerToken(req))
  if (!authUser) return jsonResponse({ error: 'Sign in to add a passkey.' }, 401)

  const user = await appUserForAuthUser(admin, authUser.id)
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
  if (!verification.verified || !verification.registrationInfo) return jsonResponse({ error: REGISTRATION_FAILED }, 400)

  const { credential, credentialDeviceType, credentialBackedUp } = verification.registrationInfo
  const { error } = await admin.from('webauthn_credentials').insert({
    user_id: user.id,
    credential_id: credential.id,
    public_key: bytesToBase64Url(credential.publicKey),
    counter: credential.counter,
    device_type: credentialDeviceType,
    backed_up: credentialBackedUp,
    transports: credential.transports ?? [],
  })
  if (error) {
    if (error.code === '23505') return jsonResponse({ error: 'This passkey is already registered.' }, 409)
    console.error('Credential insert failed', error)
    return jsonResponse({ error: 'Failed to save the passkey. Try again.' }, 500)
  }

  return jsonResponse({ ok: true }, 200)
})
