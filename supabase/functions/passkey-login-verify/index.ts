// Verifies a native passkey assertion and mints a real Supabase Auth session for the matching account.

import { verifyAuthenticationResponse } from '@simplewebauthn/server'
import { emailForAccount, linkAuthIdentity, linkedLoginEmail } from '../_shared/accounts.ts'
import { base64UrlToBytes, bytesToBase64Url, uuidToBytes } from '../_shared/bytes.ts'
import { anonClient, serviceClient } from '../_shared/clients.ts'
import { jsonResponse, readJson, servePost } from '../_shared/http.ts'
import { consumeLoginChallenge, RP_ID, RP_ORIGIN } from '../_shared/passkeys.ts'

const SIGN_IN_FAILED = 'Could not verify the passkey. Try again.'

servePost(async (req) => {
  const body = await readJson(req)
  const challengeId = body?.challenge_id
  const response = body?.response as { id?: string; response?: { userHandle?: string } } | undefined
  if (typeof challengeId !== 'string' || !response || typeof response.id !== 'string') {
    return jsonResponse({ error: 'challenge_id and response are required' }, 400)
  }

  const admin = serviceClient()

  const challenge = await consumeLoginChallenge(admin, challengeId)
  if (!challenge) return jsonResponse({ error: 'Sign-in session expired. Try again.' }, 400)

  const { data: credential } = await admin
    .from('webauthn_credentials')
    .select('*')
    .eq('credential_id', response.id)
    .maybeSingle()
  if (!credential) return jsonResponse({ error: 'Passkey not recognized.' }, 401)

  const { data: user } = await admin.from('users').select('*').eq('id', credential.user_id).maybeSingle()
  if (!user) return jsonResponse({ error: 'Account not found.' }, 404)

  const userHandle = response.response?.userHandle
  if (userHandle && userHandle !== bytesToBase64Url(uuidToBytes(user.id))) {
    return jsonResponse({ error: SIGN_IN_FAILED }, 401)
  }

  let verified = false
  let newCounter = credential.counter
  try {
    const verification = await verifyAuthenticationResponse({
      // deno-lint-ignore no-explicit-any
      response: response as any,
      expectedChallenge: challenge,
      expectedOrigin: RP_ORIGIN,
      expectedRPID: RP_ID,
      credential: {
        id: credential.credential_id,
        publicKey: base64UrlToBytes(credential.public_key),
        counter: credential.counter,
        transports: credential.transports,
      },
    })
    verified = verification.verified
    newCounter = verification.authenticationInfo.newCounter
  } catch (err) {
    console.error('Authentication verification threw', err)
  }
  if (!verified) return jsonResponse({ error: SIGN_IN_FAILED }, 401)

  await admin
    .from('webauthn_credentials')
    .update({ counter: newCounter, last_used_at: new Date().toISOString() })
    .eq('id', credential.id)

  let loginEmail = await linkedLoginEmail(admin, user)
  if (!loginEmail) {
    const email = await emailForAccount(admin, user.id)
    if (!email) return jsonResponse({ error: 'Could not start your session. Try again.' }, 500)
    const created = await admin.auth.admin.createUser({ email, email_confirm: true })
    if (created.error) {
      const taken = created.error.code === 'email_exists' || /already/i.test(created.error.message)
      console.error('createUser failed', created.error.message)
      return taken
        ? jsonResponse({ error: 'Sign in with your email once to finish linking this account.' }, 409)
        : jsonResponse({ error: 'Could not start your session. Try again.' }, 500)
    }
    loginEmail = email
  }

  const { data: linkData, error: linkError } = await admin.auth.admin.generateLink({ type: 'magiclink', email: loginEmail })
  const tokenHash = linkData?.properties?.hashed_token
  if (linkError || !tokenHash) {
    console.error('generateLink failed', linkError?.message)
    return jsonResponse({ error: 'Could not start your session. Try again.' }, 500)
  }

  const { data: session, error: sessionError } = await anonClient().auth.verifyOtp({ token_hash: tokenHash, type: 'magiclink' })
  if (sessionError || !session.session || !session.user) {
    console.error('verifyOtp failed', sessionError?.message)
    return jsonResponse({ error: 'Could not start your session. Try again.' }, 500)
  }

  if (!(await linkAuthIdentity(admin, session.user.id, user.id, 'passkey'))) {
    return jsonResponse({ error: 'This sign-in is linked to a different account.' }, 409)
  }
  // Keeps the RN app (which resolves accounts by users.auth_user_id) working for this identity.
  await admin.from('users').update({ auth_user_id: session.user.id }).eq('id', user.id).is('auth_user_id', null)

  return jsonResponse(
    { access_token: session.session.access_token, refresh_token: session.session.refresh_token },
    200,
  )
})
