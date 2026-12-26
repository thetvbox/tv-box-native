import { assert, assertEquals } from '@std/assert'
import { withApple } from './apple_stub.ts'
import { admin, ok } from './clients.ts'
import { type Answer, failing, withFetch } from './fetch_stub.ts'
import { invoke } from './invoke.ts'

const alertReport = (body: unknown) => invoke('alert-member-report', { method: 'POST', body: JSON.stringify(body) })

/** A fresh report of one new member by another, with a third as moderator, removed with all three afterwards. */
async function withReport(run: (reportId: string, moderatorId: string) => Promise<void>) {
  const suffix = crypto.randomUUID().slice(0, 8)
  const { data: users, error } = await admin
    .from('users')
    .insert(['by', 'of', 'mod'].map((role) => ({ email: `report-${role}-${suffix}@test.dev`, username: `report${role}${suffix}` })))
    .select('id')
  assert(!error, error?.message)
  const [reporter, reported, moderator] = users!
  try {
    const { data: report, error: reportError } = await admin
      .from('member_reports')
      .insert({ reporter_id: reporter.id, reported_id: reported.id, reason: 'spam' })
      .select('id')
      .single()
    assert(!reportError, reportError?.message)
    const { error: moderatorError } = await admin.from('moderators').insert({ user_id: moderator.id })
    assert(!moderatorError, moderatorError?.message)
    await run(report!.id, moderator.id)
  } finally {
    await admin.from('users').delete().in('id', users!.map((user) => user.id))
  }
}

Deno.test('alert-member-report answers only POSTs that name a report, and waits for APNs keys', async () => {
  const get = await invoke('alert-member-report', { method: 'GET' })
  assertEquals(get.status, 405)
  await get.body?.cancel()
  const missing = await alertReport({})
  assertEquals(missing.status, 400)
  await missing.body?.cancel()
  const unset = await alertReport({ id: crypto.randomUUID() })
  assertEquals(unset.status, 503)
  await unset.body?.cancel()
  await withApple(ok, async () => {
    const unknown = await alertReport({ id: crypto.randomUUID() })
    assertEquals(unknown.status, 404)
    await unknown.body?.cancel()
  })
})

Deno.test('alert-member-report pushes a new report to the moderators, once', async () => {
  await withReport(async (id, moderatorId) => {
    const { error } = await admin.from('apns_devices').insert({ token: '7'.repeat(64), user_id: moderatorId, environment: 'sandbox' })
    assert(!error, error?.message)
    await withApple(ok, async (pushes) => {
      assertEquals(await (await alertReport({ id })).json(), { sent: 1, removed: 0 })
      const { aps } = await pushes[0].json()
      assertEquals(aps.alert.title, 'New Member Report')
      assert(aps.alert.body.endsWith('was reported for spam or a fake account. Review it within 24 hours.'), aps.alert.body)
      assertEquals(aps['thread-id'], 'member-reports')
      const again = await alertReport({ id })
      assertEquals(again.status, 404)
      await again.body?.cancel()
    })
  })
})

Deno.test('alert-member-report leaves a report unalerted when nobody could be told', async () => {
  await withReport(async (id, moderatorId) => {
    const alertedAt = async () => (await admin.from('member_reports').select('alerted_at').eq('id', id).single()).data?.alerted_at
    await withApple(ok, async (pushes) => {
      const failures: [Answer, number][] = [
        [failing('GET', '/rest/v1/moderators'), 500],
        [failing('PATCH', '/rest/v1/member_reports'), 500],
        [failing('GET', '/rest/v1/apns_devices'), 503],
        [() => undefined, 503],
      ]
      for (const [failure, status] of failures) {
        await withFetch(failure, async () => {
          const res = await alertReport({ id })
          assertEquals(res.status, status)
          await res.body?.cancel()
        })
        assertEquals(await alertedAt(), null)
      }
      assertEquals(pushes.length, 0)
      await admin.from('apns_devices').insert({ token: '6'.repeat(64), user_id: moderatorId, environment: 'sandbox' })
      assertEquals(await (await alertReport({ id })).json(), { sent: 1, removed: 0 })
    })
  })
})
