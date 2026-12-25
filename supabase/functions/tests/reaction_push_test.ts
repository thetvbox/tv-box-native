import { assert, assertEquals } from 'jsr:@std/assert@1'
import { createClient } from 'jsr:@supabase/supabase-js@2'
import { reactionPayload } from '../_shared/reaction_push.ts'
import { withApple } from './apple_stub.ts'
import { failing, withFetch } from './fetch_stub.ts'
import { invoke } from './invoke.ts'

const url = Deno.env.get('SUPABASE_URL') ?? 'http://127.0.0.1:54321'
const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
const admin = createClient(url, serviceKey, { auth: { persistSession: false } })
const push = (body: unknown, method = 'POST') => invoke('reaction-push', { method, body: method === 'POST' ? JSON.stringify(body) : undefined })
const ok = () => new Response(null, { status: 200 })

Deno.test('a reaction push reads like a Tapback', () => {
  const payload = reactionPayload({
    recipient_id: 'ben', reactor_id: 'ann', event_key: 'show-1', reactor: 'ann', emoji: '🔥', about: 'your rating of Andor',
  })
  assertEquals((payload.aps as { alert: { body: string } }).alert.body, '@ann reacted 🔥 to your rating of Andor')
  assertEquals(payload.type, 'reaction')
  const unnamed = reactionPayload({ recipient_id: 'ben', reactor_id: 'ann', event_key: 'show-9', reactor: 'ann', emoji: '👏', about: null })
  assertEquals((unnamed.aps as { alert: { body: string } }).alert.body, '@ann reacted 👏 to your activity')
})

Deno.test('reaction-push answers only POSTs with an id, waits for APNs keys, and says when it cannot read', async () => {
  // One at a time: the function loads on its first call, and a second call alongside would find it half loaded.
  const cases: [unknown, string, number][] = [[{}, 'GET', 405], [{}, 'POST', 400], [{ id: crypto.randomUUID() }, 'POST', 503]]
  for (const [body, method, status] of cases) {
    const res = await push(body, method)
    assertEquals(res.status, status)
    await res.body?.cancel()
  }
  await withApple(ok, async () => {
    await withFetch(failing('POST', '/rest/v1/rpc/reaction_push'), async () => {
      const res = await push({ id: crypto.randomUUID() })
      assertEquals(res.status, 500)
      await res.body?.cancel()
    })
    const unknown = await push({ id: crypto.randomUUID() })
    assertEquals(await unknown.json(), { sent: 0 })
  })
})

/** Ben rated Andor and has an iPhone; Ann reacts to it. */
async function withReaction(run: (token: string, reactionId: string) => Promise<void>) {
  const suffix = crypto.randomUUID().slice(0, 8)
  const { data: users, error } = await admin
    .from('users')
    .insert(['ann', 'ben'].map((name) => ({ email: `react-${name}-${suffix}@test.dev`, username: `react${name}${suffix}` })))
    .select('id, username')
  assert(!error, error?.message)
  const [ann, ben] = users!
  const token = `${suffix}${'c'.repeat(56)}`
  try {
    await admin.from('show_ratings').insert({ user_id: ben.id, show_id: 1, show_name: 'Andor', rating: 5 })
    await admin.from('apns_devices').insert({ token, user_id: ben.id, environment: 'sandbox' })
    const { data: reaction, error: reactError } = await admin.from('activity_reactions')
      .insert({ event_user_id: ben.id, event_key: 'show-1', user_id: ann.id, emoji: '🔥' }).select('id').single()
    assert(!reactError, reactError?.message)
    await run(token, reaction!.id)
  } finally {
    await admin.from('users').delete().in('id', users!.map((user) => user.id))
  }
}

Deno.test('reaction-push tells the member once, however often the reaction comes back', async () => {
  await withReaction(async (token, reactionId) => {
    await withApple(ok, async (pushes) => {
      const first = await push({ id: reactionId })
      assertEquals(first.status, 200)
      await first.body?.cancel()
      const mine = pushes.filter((sent) => sent.url.endsWith(token))
      assertEquals(mine.length, 1)
      const payload = await mine[0].json()
      assert(payload.aps.alert.body.endsWith('reacted 🔥 to your rating of Andor'))

      const again = await push({ id: reactionId })
      assertEquals(await again.json(), { sent: 0 })
      assertEquals(pushes.filter((sent) => sent.url.endsWith(token)).length, 1)
    })
  })
})

Deno.test('reaction-push sends nothing when the phones cannot be read', async () => {
  await withReaction(async (token, reactionId) => {
    await withApple(ok, async (pushes) => {
      await withFetch(failing('GET', '/rest/v1/apns_devices'), async () => {
        const res = await push({ id: reactionId })
        assertEquals(res.status, 200)
        await res.body?.cancel()
      })
      assertEquals(pushes.filter((sent) => sent.url.endsWith(token)).length, 0)
    })
  })
})

Deno.test('reaction-push stays quiet when another call already claimed the reaction', async () => {
  await withReaction(async (token, reactionId) => {
    await withApple(ok, async (pushes) => {
      await withFetch(failing('POST', '/rest/v1/reaction_pushes'), async () => {
        const res = await push({ id: reactionId })
        assertEquals(await res.json(), { sent: 0 })
      })
      assertEquals(pushes.filter((sent) => sent.url.endsWith(token)).length, 0)
    })
  })
})
