import { assert, assertEquals } from '@std/assert'
import { clock, DAY_MS, type DigestEntry, digestAlert, digestPayload, isDigestTime, weekStart } from '../_shared/weekly_digest.ts'
import { withApple } from './apple_stub.ts'
import { admin, ok } from './clients.ts'
import { failing, withFetch } from './fetch_stub.ts'
import { invoke } from './invoke.ts'

/** The coming Sunday at the hour the digest goes out, whatever day the tests run. */
const sunday = new Date(`${weekStart(new Date())}T14:00:00Z`)
clock.now = () => new Date(sunday.getTime() + 7 * 24 * 60 * 60 * 1000)
const runDigest = (init: RequestInit = { method: 'POST', body: '{}' }) => invoke('weekly-digest', init)

function entry(friend: string, episodes: number, show: string): DigestEntry {
  return { recipient_id: 'me', friend_username: friend, episodes, top_show: show }
}

Deno.test('the digest names the two busiest friends and counts the rest', () => {
  assertEquals(digestAlert([entry('ben', 1, 'Andor')]), {
    title: 'Your Friends This Week',
    body: '@ben watched 1 episode, including Andor',
  })
  assertEquals(
    digestAlert([entry('ben', 4, 'Andor'), entry('cal', 2, 'Lost'), entry('dee', 1, 'Shōgun')]).body,
    '@ben watched 4 episodes, including Andor · @cal watched 2 episodes, including Lost · 1 more friend watched too',
  )
  const crowd = [entry('a', 9, 'X'), entry('b', 8, 'Y'), entry('c', 3, 'Z'), entry('d', 1, 'W')]
  assert(digestAlert(crowd).body.endsWith(' · 2 more friends watched too'))
  assertEquals(digestPayload(crowd).type, 'weekly_digest')
})

Deno.test('every run in the same week counts as the same digest', () => {
  assertEquals(weekStart(new Date('2026-12-23T10:00:00Z')), '2026-12-20')
  assertEquals(weekStart(new Date('2026-12-20T14:00:00Z')), '2026-12-20')
  assertEquals(weekStart(new Date('2026-12-26T23:59:00Z')), '2026-12-20')
})

Deno.test('weekly-digest goes out only on Sundays, from the hour it is scheduled for', async () => {
  assert(isDigestTime(new Date('2026-12-20T14:00:00Z')) && isDigestTime(new Date('2026-12-20T23:59:00Z')))
  assert(!isDigestTime(new Date('2026-12-20T13:59:00Z')) && !isDigestTime(new Date('2026-12-23T15:00:00Z')))
  const { now } = clock
  clock.now = () => new Date('2026-12-23T15:00:00Z')
  const midweek = await runDigest()
  clock.now = now
  assertEquals(midweek.status, 403)
  await midweek.body?.cancel()
})

Deno.test('weekly-digest answers only POSTs, waits for APNs keys, and says when the week cannot be read', async () => {
  const get = await runDigest({ method: 'GET' })
  assertEquals(get.status, 405)
  await get.body?.cancel()
  const unset = await runDigest()
  assertEquals(unset.status, 503)
  await unset.body?.cancel()
  await withApple(ok, async () => {
    await withFetch(failing('POST', '/rest/v1/rpc/weekly_digest_entries'), async () => {
      const failed = await runDigest()
      assertEquals(failed.status, 500)
      await failed.body?.cancel()
    })
  })
})

/** A member with an iPhone who follows a friend who watched three Andor the day before the digest, and a member who turned the digest off. */
async function withWeek(run: (tokens: { me: string; quiet: string }, friend: string) => Promise<void>) {
  const suffix = crypto.randomUUID().slice(0, 8)
  const { data: users, error } = await admin
    .from('users')
    .insert(['me', 'pal', 'quiet'].map((role) => ({ email: `digest-${role}-${suffix}@test.dev`, username: `digest${role}${suffix}` })))
    .select('id, username')
  assert(!error, error?.message)
  const [me, pal, quiet] = users!
  const tokens = { me: `${suffix}${'e'.repeat(56)}`, quiet: `${suffix}${'f'.repeat(56)}` }
  try {
    await admin.from('follows').insert([{ follower_id: me.id, followed_id: pal.id }, { follower_id: quiet.id, followed_id: pal.id }])
    await admin.from('apns_devices').insert([
      { token: tokens.me, user_id: me.id, environment: 'sandbox' },
      { token: tokens.quiet, user_id: quiet.id, environment: 'sandbox' },
    ])
    await admin.from('weekly_digest_opt_outs').insert({ user_id: quiet.id })
    const dayBefore = new Date(clock.now().getTime() - DAY_MS).toISOString()
    const watched = [1, 2, 3].map((episode) => ({
      user_id: pal.id, show_id: 1, show_name: 'Andor', season_number: 1, episode_number: episode, watched_at: dayBefore,
    }))
    const { error: watchError } = await admin.from('episode_watched').insert(watched)
    assert(!watchError, watchError?.message)
    await run(tokens, pal.username)
  } finally {
    await admin.from('users').delete().in('id', users!.map((user) => user.id))
  }
}

Deno.test('weekly-digest pushes each member their friends\' week once, and none to members who turned it off', async () => {
  await withWeek(async (tokens, friend) => {
    await withApple(ok, async (pushes) => {
      const first = await runDigest()
      assertEquals(first.status, 200)
      await first.body?.cancel()
      const mine = pushes.filter((push) => push.url.endsWith(tokens.me))
      assertEquals(mine.length, 1)
      const payload = await mine[0].json()
      assertEquals(payload.aps.alert.body, `@${friend} watched 3 episodes, including Andor`)
      assertEquals(payload.aps['thread-id'], 'weekly-digest')
      assertEquals(pushes.filter((push) => push.url.endsWith(tokens.quiet)).length, 0)

      const again = await runDigest()
      await again.body?.cancel()
      assertEquals(pushes.filter((push) => push.url.endsWith(tokens.me)).length, 1)
    })
  })
})

Deno.test('weekly-digest can reach a member later when their phones could not be read', async () => {
  await withWeek(async (tokens) => {
    await withApple(ok, async (pushes) => {
      await withFetch(failing('GET', '/rest/v1/apns_devices'), async () => {
        const run = await runDigest()
        assertEquals(run.status, 200)
        await run.body?.cancel()
      })
      assertEquals(pushes.filter((push) => push.url.endsWith(tokens.me)).length, 0)
      await (await runDigest()).body?.cancel()
      assertEquals(pushes.filter((push) => push.url.endsWith(tokens.me)).length, 1)
    })
  })
})
