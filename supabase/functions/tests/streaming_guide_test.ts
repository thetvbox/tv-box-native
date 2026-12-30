import { assert, assertEquals } from '@std/assert'
import {
  apiAccess,
  changedShows,
  CHART_REFRESH_CALLS,
  CHART_SERVICES,
  charts,
  chartsAge,
  dayOf,
  links,
  DAILY_READS,
  MONTHLY_CALLS,
  pacedChartCalls,
  spend,
  tmdbShowID,
  topShows,
  watchLinks,
  withoutDeparted,
} from '../_shared/streaming_guide.ts'
import { type Answer, failing, withFetch } from './fetch_stub.ts'
import { admin, anonKey, sessionToken } from './clients.ts'
import { invoke } from './invoke.ts'

const access = { base: 'https://api.movieofthenight.com/v4', headers: { 'X-API-Key': 'test-key' } }
const DAY_MS = 24 * 60 * 60 * 1000

const severance = { tmdbId: 'tv/95396', title: 'Severance' }
const bear = { tmdbId: 'tv/136315', title: 'The Bear' }
const movie = { tmdbId: 'movie/603', title: 'The Matrix' }

/** Answers the API the way it would, counting the calls, and failing the paths given. */
function streamingAPI(calls: string[], failing: string[] = []): Answer {
  return (request) => {
    const requested = new URL(request.url)
    if (requested.host !== 'api.movieofthenight.com') return undefined
    const path = requested.pathname.replace('/v4', '')
    calls.push(`${path}?${requested.searchParams.get('change_type') ?? requested.searchParams.get('service') ?? ''}`)
    if (failing.some((prefix) => path.startsWith(prefix))) return new Response('down', { status: 503 })
    if (path === '/shows/top') return Response.json([severance, movie, bear])
    if (path === '/changes') {
      const leaving = requested.searchParams.get('change_type') === 'expiring'
      const netflix = { id: 'netflix' }
      return Response.json({
        changes: [
          { showId: '1', service: netflix, timestamp: leaving ? 1796083200 : undefined },
          { showId: '2', service: netflix },
          { showId: '3', service: { id: 'prime' } },
        ],
        shows: { 1: leaving ? bear : severance, 2: movie, 3: severance },
      })
    }
    if (path === '/shows/tv/95396') {
      return Response.json({
        streamingOptions: {
          us: [
            { service: { id: 'apple', name: 'Apple TV' }, type: 'subscription', link: 'https://tv.apple.com/show/severance' },
            {
              service: { id: 'apple', name: 'Apple TV' },
              type: 'subscription',
              link: 'https://tv.apple.com/show/severance',
              videoLink: 'https://tv.apple.com/episode/1',
            },
            { service: { id: 'prime', name: 'Prime Video' }, type: 'buy', link: 'https://amazon.com/severance' },
          ],
        },
      })
    }
    return new Response('not found', { status: 404 })
  }
}

async function forget(region: string) {
  await admin.from('streaming_charts').delete().eq('region', region)
  await admin.from('show_watch_links').delete().eq('region', region)
  await admin.from('streaming_api_usage').delete().neq('kind', '')
}

/** Turns every request down, as the API does for a country it doesn't cover. */
function refusing(calls: string[]): Answer {
  return (request) => {
    const { host, pathname } = new URL(request.url)
    if (host !== 'api.movieofthenight.com') return undefined
    calls.push(pathname)
    return new Response('unsupported country', { status: 400 })
  }
}

/** Uses up this month's allowance for a kind, as a busy month would. */
async function exhaust(kind: keyof typeof MONTHLY_CALLS) {
  await admin.from('streaming_api_usage').delete().eq('kind', kind)
  assert(await spend(admin, kind, MONTHLY_CALLS[kind]))
}

async function signedIn(): Promise<{ token: string; id: string }> {
  const email = `guide-${crypto.randomUUID().slice(0, 8)}@test.dev`
  await admin.auth.admin.createUser({ email, email_confirm: true })
  const { token, authUserId } = await sessionToken(email)
  return { token, id: authUserId }
}

async function callGuide(body: unknown, token = anonKey) {
  const response = await invoke('streaming-guide', {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json', apikey: anonKey },
    body: JSON.stringify(body),
  })
  return { status: response.status, body: await response.json() }
}

Deno.test('the API names series by TMDB number, and movies are left out', () => {
  assertEquals(tmdbShowID('tv/95396'), 95396)
  assertEquals(tmdbShowID('movie/603'), null)
  assertEquals(tmdbShowID(95396), null)
  assertEquals(dayOf(1796083200), '2026-12-01')
  assertEquals(dayOf(undefined), undefined)
})

Deno.test('a top list keeps its series in order, once each', () => {
  assertEquals(topShows([severance, movie, bear, severance]), [
    { tmdbId: 95396, title: 'Severance' },
    { tmdbId: 136315, title: 'The Bear' },
  ])
  assertEquals(topShows({ message: 'not a list' }), [])
})

Deno.test('changes keep the series they name, dated when the date is known, for one service when asked', () => {
  const answer = {
    changes: [{ showId: 'a', timestamp: 1796083200, service: { id: 'netflix' } }, { showId: 'b' }, { showId: 'gone' }],
    shows: { a: bear, b: severance },
  }
  assertEquals(changedShows(answer), [{ tmdbId: 136315, title: 'The Bear', date: '2026-12-01' }, { tmdbId: 95396, title: 'Severance' }])
  assertEquals(changedShows(answer, 'netflix'), [{ tmdbId: 136315, title: 'The Bear', date: '2026-12-01' }])
  assertEquals(changedShows(null), [])
})

Deno.test('watch links keep one subscription link per service, preferring one straight to the video', () => {
  const show = {
    streamingOptions: {
      us: [
        { service: { id: 'netflix', name: 'Netflix' }, type: 'subscription', link: 'https://netflix.com/title/1' },
        { service: { id: 'netflix', name: 'Netflix' }, type: 'subscription', link: 'https://netflix.com/title/1', videoLink: 'https://netflix.com/watch/2' },
        { service: { id: 'tubi', name: 'Tubi' }, type: 'free', link: 'https://tubi.tv/1' },
        { service: { id: 'pluto' }, type: 'free', link: 'https://pluto.tv/1' },
        { service: { id: 'apple', name: 'Apple TV' }, type: 'rent', link: 'https://tv.apple.com/1' },
        { type: 'subscription', link: 'https://nowhere.example' },
      ],
    },
  }
  assertEquals(watchLinks(show, 'us'), [
    { service: 'netflix', name: 'Netflix', link: 'https://netflix.com/title/1', videoLink: 'https://netflix.com/watch/2' },
    { service: 'tubi', name: 'Tubi', link: 'https://tubi.tv/1' },
    { service: 'pluto', name: 'pluto', link: 'https://pluto.tv/1' },
  ])
  assertEquals(watchLinks(show, 'gb'), [])
  assertEquals(watchLinks(null, 'us'), [])
})

Deno.test('the key comes from Movie of the Night first, then RapidAPI, and is optional', () => {
  assertEquals(apiAccess(() => undefined), null)
  assertEquals(apiAccess((name) => (name === 'STREAMING_AVAILABILITY_KEY' ? 'own' : 'rapid'))?.headers, { 'X-API-Key': 'own' })
  const rapid = apiAccess((name) => (name === 'STREAMING_AVAILABILITY_RAPIDAPI_KEY' ? 'rapid' : undefined))
  assertEquals(rapid?.base, 'https://streaming-availability.p.rapidapi.com')
  assertEquals(rapid?.headers['X-RapidAPI-Key'], 'rapid')
})

Deno.test('charts are read once a day in a few calls and served from the cache in between', async () => {
  await forget('zx')
  const calls: string[] = []
  await withFetch(streamingAPI(calls), async () => {
    const now = Date.now()
    const first = await charts(admin, crypto.randomUUID(), 'zx', access, now)
    assertEquals(first.map((chart) => chart.service), CHART_SERVICES.map((service) => service.id))
    assertEquals(first[0].top.map((show) => show.title), ['Severance', 'The Bear'])
    assertEquals(first[0].arriving, [{ tmdbId: 95396, title: 'Severance' }])
    assertEquals(first[0].leaving, [{ tmdbId: 136315, title: 'The Bear', date: '2026-12-01' }])
    assertEquals(first[1].arriving, [{ tmdbId: 95396, title: 'Severance' }])
    assertEquals(calls.length, CHART_REFRESH_CALLS)

    assertEquals(await charts(admin, crypto.randomUUID(), 'zx', access, now + DAY_MS / 4), first)
    assertEquals(calls.length, CHART_REFRESH_CALLS)
    await charts(admin, crypto.randomUUID(), 'zx', access, now + DAY_MS * 2)
    assertEquals(calls.length, CHART_REFRESH_CALLS * 2)
  })
  await forget('zx')
})

Deno.test('a refresh where no top list answers keeps the cached charts, and lists that fail are left empty', async () => {
  await forget('zw')
  const now = Date.now()
  await withFetch(streamingAPI([], ['/changes']), async () => {
    const partial = await charts(admin, crypto.randomUUID(), 'zw', access, now)
    assertEquals(partial[0].arriving, [])
    assertEquals(partial[0].top.length, 2)
  })
  await withFetch(streamingAPI([], ['/shows/top']), async () => {
    const kept = await charts(admin, crypto.randomUUID(), 'zw', access, now + DAY_MS * 2)
    assertEquals(kept[0].top.length, 2)
  })
  await forget('zw')
  const calls: string[] = []
  await withFetch(streamingAPI(calls, ['/shows/top']), async () => {
    assertEquals(await charts(admin, crypto.randomUUID(), 'zw', access, now), [])
    assertEquals(calls.length, CHART_REFRESH_CALLS)
    // Left alone for an hour after failing, so an outage doesn't spend the month's calls.
    assertEquals(await charts(admin, crypto.randomUUID(), 'zw', access, now), [])
    assertEquals(calls.length, CHART_REFRESH_CALLS)
  })
  assertEquals(await charts(admin, crypto.randomUUID(), 'zw', null, now), [])
})

Deno.test("a country the API doesn't cover is asked about once, not at every visit", async () => {
  await forget('zq')
  const calls: string[] = []
  const now = Date.now()
  await withFetch(refusing(calls), async () => {
    for (const day of [0, 2]) {
      assertEquals(await charts(admin, crypto.randomUUID(), 'zq', access, now + DAY_MS * day), [])
      assertEquals(await links(admin, crypto.randomUUID(), 95396, 'zq', access, now + DAY_MS * day), [])
    }
    assertEquals(calls.length, CHART_REFRESH_CALLS + 1)
  })
  await forget('zq')

  // A country it has answered for is asked about again within hours.
  await withFetch(streamingAPI([]), async () => {
    await charts(admin, crypto.randomUUID(), 'zq', access, now)
  })
  await withFetch(refusing([]), async () => {
    assertEquals((await charts(admin, crypto.randomUUID(), 'zq', access, now + DAY_MS * 2))[0].top.length, 2)
  })
  const { data: held } = await admin.from('streaming_charts').select('claimed_until').eq('region', 'zq').single()
  assert(Date.parse(held!.claimed_until) < now + DAY_MS * 3)
  await forget('zq')

  // Links already kept outlast a refusal.
  await withFetch(streamingAPI([]), async () => {
    assertEquals((await links(admin, crypto.randomUUID(), 95396, 'us', access, now)).length, 1)
  })
  await withFetch(refusing(calls), async () => {
    assertEquals((await links(admin, crypto.randomUUID(), 95396, 'us', access, now + DAY_MS * 31)).length, 1)
  })
  await admin.from('show_watch_links').delete().eq('region', 'us').eq('show_id', 95396)
})

Deno.test("past the month's allowance, or while another request refreshes, the API is left alone", async () => {
  await forget('zs')
  const calls: string[] = []
  const now = Date.now()
  await withFetch(streamingAPI(calls), async () => {
    await exhaust('charts')
    assertEquals(await charts(admin, crypto.randomUUID(), 'zs', access, now), [])
    await exhaust('links')
    assertEquals(await links(admin, crypto.randomUUID(), 95396, 'zs', access, now), [])
    await admin.from('streaming_api_usage').delete().neq('kind', '')

    const claim = { p_region: 'zs', p_stale_before: new Date(now).toISOString(), p_hold: '5 minutes' }
    const { data: claimed } = await admin.rpc('claim_streaming_charts', claim)
    assert(claimed === true)
    assertEquals(await charts(admin, crypto.randomUUID(), 'zs', access, now), [])
    assertEquals(calls, [])
  })
  await withFetch(failing('POST', '/rest/v1/rpc/spend_streaming_calls'), async () => {
    assertEquals(await spend(admin, 'links', 1), false)
  })
  await forget('zs')
})

Deno.test('chart calls are paced so the allowance lasts to the end of the month', () => {
  const first = pacedChartCalls(Date.UTC(2027, 0, 1))
  assert(first >= CHART_REFRESH_CALLS * 5 && first < MONTHLY_CALLS.charts / 5)
  const middle = pacedChartCalls(Date.UTC(2027, 0, 16))
  assert(middle > MONTHLY_CALLS.charts / 2 && middle < MONTHLY_CALLS.charts)
  assertEquals(pacedChartCalls(Date.UTC(2027, 0, 31, 23)), MONTHLY_CALLS.charts)

  assertEquals(chartsAge(1, Date.UTC(2027, 0, 1)), DAY_MS)
  // Twelve countries asking every hour each get fresh charts within the week, all month long.
  let spent = 0
  const read = new Array<number>(12).fill(Date.UTC(2026, 11, 31))
  for (let now = Date.UTC(2027, 0, 1); now < Date.UTC(2027, 1, 1); now += DAY_MS / 24) {
    read.forEach((last, country) => {
      assert(now - last < DAY_MS * 7)
      if (now - last < chartsAge(12, now) || spent + CHART_REFRESH_CALLS > pacedChartCalls(now)) return
      spent += CHART_REFRESH_CALLS
      read[country] = now
    })
  }
  assert(spent <= MONTHLY_CALLS.charts)
})

Deno.test('charts of many countries are each read less often', async () => {
  await forget('zo')
  const now = Date.now()
  const regions = Array.from({ length: 12 }, (_, index) => `y${String.fromCharCode(97 + index)}`)
  await admin.from('streaming_charts').insert(regions.map((region) => ({ region, charts: [], fetched_at: new Date(now).toISOString() })))
  const calls: string[] = []
  await withFetch(streamingAPI(calls), async () => {
    await charts(admin, crypto.randomUUID(), 'zo', access, now)
    await charts(admin, crypto.randomUUID(), 'zo', access, now + DAY_MS * 2)
    assertEquals(calls.length, CHART_REFRESH_CALLS)
    await charts(admin, crypto.randomUUID(), 'zo', access, now + DAY_MS * 7)
    assertEquals(calls.length, CHART_REFRESH_CALLS * 2)
  })
  // When the countries can't be counted, charts are read again after a day as usual.
  const [uncounted, api] = [failing('HEAD', '/rest/v1/streaming_charts'), streamingAPI(calls)]
  await withFetch((request) => uncounted(request) ?? api(request), async () => {
    await charts(admin, crypto.randomUUID(), 'zo', access, now + DAY_MS * 8.5)
    assertEquals(calls.length, CHART_REFRESH_CALLS * 3)
  })
  await admin.from('streaming_charts').delete().in('region', regions)
  await forget('zo')
})

Deno.test("ahead of the month's pace, charts wait without using up the login's reads", async () => {
  await forget('zp')
  const login = crypto.randomUUID()
  const now = Date.UTC(new Date().getUTCFullYear(), new Date().getUTCMonth(), 1)
  const month = new Date(now).toISOString().slice(0, 10)
  await admin.from('streaming_api_usage').insert({ month, kind: 'charts', calls: pacedChartCalls(now) })
  const calls: string[] = []
  await withFetch(streamingAPI(calls), async () => {
    for (let visit = 0; visit <= DAILY_READS.charts; visit++) {
      assertEquals(await charts(admin, login, 'zp', access, now), [])
    }
    assertEquals(calls, [])
    await admin.from('streaming_api_usage').delete().neq('kind', '')
    assertEquals((await charts(admin, login, 'zp', access, now))[0].top.length, 2)
  })
  await forget('zp')
})

Deno.test('a kept chart stops calling a show leaving once its last day is over', () => {
  const show = (title: string, date?: string) => ({ tmdbId: 1, title, date })
  const chart = { service: 'netflix', name: 'Netflix', top: [show('Top')], arriving: [], leaving: [
    show('Gone', '2026-12-28'), show('Today', '2026-12-29'), show('Later', '2027-01-04'), show('Someday'),
  ] }
  const left = (now: number) => withoutDeparted([chart], now)[0].leaving.map((leaving) => leaving.title)
  // One in the morning in UTC is still the evening before in the Americas.
  assertEquals(left(Date.UTC(2026, 11, 30, 1)), ['Today', 'Later', 'Someday'])
  assertEquals(left(Date.UTC(2026, 11, 30, 13)), ['Later', 'Someday'])
  assertEquals(withoutDeparted([chart], 0)[0].top, chart.top)
})

Deno.test('watch links are read once a month, a show the API lacks has none, and a failed read keeps the cache', async () => {
  await forget('zv')
  const calls: string[] = []
  const now = Date.now()
  await withFetch(streamingAPI(calls), async () => {
    const found = await links(admin, crypto.randomUUID(), 95396, 'zv', { ...access }, now)
    assertEquals(found, [])
    await forget('zv')
  })
  await withFetch(streamingAPI(calls), async () => {
    const severanceLinks = await links(admin, crypto.randomUUID(), 95396, 'us', access, now)
    assertEquals(severanceLinks, [
      { service: 'apple', name: 'Apple TV', link: 'https://tv.apple.com/show/severance', videoLink: 'https://tv.apple.com/episode/1' },
    ])
    const before = calls.length
    assertEquals(await links(admin, crypto.randomUUID(), 95396, 'us', access, now + DAY_MS * 20), severanceLinks)
    assertEquals(calls.length, before)
    assertEquals(await links(admin, crypto.randomUUID(), 1, 'us', access, now), [])
  })
  await withFetch(streamingAPI([], ['/shows/tv']), async () => {
    assertEquals((await links(admin, crypto.randomUUID(), 95396, 'us', access, now + DAY_MS * 31)).length, 1)
  })
  assertEquals(await links(admin, crypto.randomUUID(), 2, 'us', null, now), [])
  await admin.from('show_watch_links').delete().eq('region', 'us').in('show_id', [1, 95396])
})

Deno.test('one login causes only so many fresh reads in a day, and others still get theirs', async () => {
  await forget('zr')
  const login = crypto.randomUUID()
  const calls: string[] = []
  await withFetch(streamingAPI(calls), async () => {
    for (let show = 1; show <= DAILY_READS.links; show++) await links(admin, login, show, 'zr', access)
    assertEquals(calls.length, DAILY_READS.links)
    await links(admin, login, 95396, 'zr', access)
    assertEquals(calls.length, DAILY_READS.links)
    await links(admin, crypto.randomUUID(), 95396, 'zr', access)
    assertEquals(calls.length, DAILY_READS.links + 1)
  })
  await withFetch(failing('POST', '/rest/v1/rpc/spend_attempt'), async () => {
    assertEquals(await charts(admin, login, 'zr', access), [])
  })
  await admin.from('show_watch_links').delete().eq('region', 'zr')
  await forget('zr')
})

Deno.test('a cache that cannot be written still answers with what was just read', async () => {
  await forget('zt')
  const unwritable = (table: string): Answer => {
    const cache = failing('POST', `/rest/v1/${table}`)
    const api = streamingAPI([])
    return (request) => cache(request) ?? api(request)
  }
  await withFetch(unwritable('streaming_charts'), async () => {
    assertEquals((await charts(admin, crypto.randomUUID(), 'zt', access))[0].top.length, 2)
  })
  await withFetch(unwritable('show_watch_links'), async () => {
    assertEquals((await links(admin, crypto.randomUUID(), 95396, 'us', access)).length, 1)
  })
  assertEquals(await charts(admin, crypto.randomUUID(), 'zt', null), [])
  await admin.from('show_watch_links').delete().eq('region', 'us').eq('show_id', 95396)
})

Deno.test('someone signed out gets what is already kept, and never spends a call', async () => {
  await forget('zv')
  Deno.env.set('STREAMING_AVAILABILITY_KEY', 'test-key')
  const calls: string[] = []
  await withFetch(streamingAPI(calls), async () => {
    assertEquals(await callGuide({ action: 'charts', region: 'zv' }), { status: 200, body: { charts: [] } })
    assertEquals(await callGuide({ action: 'links', region: 'zv', showID: 95396 }), { status: 200, body: { links: [] } })
    assertEquals(calls, [])
    await charts(admin, crypto.randomUUID(), 'zv', access)
    const spent = calls.length
    assertEquals((await callGuide({ action: 'charts', region: 'zv' })).body.charts[0].top[0].title, 'Severance')
    assertEquals(calls.length, spent)
  })
  Deno.env.delete('STREAMING_AVAILABILITY_KEY')
  await forget('zv')
})

Deno.test('streaming-guide checks what it is asked, and refreshes for a member', async () => {
  const { token, id } = await signedIn()
  assertEquals((await callGuide({ action: 'charts', region: 'usa' }, token)).status, 400)
  assertEquals((await callGuide({ action: 'links', region: 'us', showID: 'severance' }, token)).status, 400)
  assertEquals((await callGuide({ action: 'everything', region: 'us' }, token)).status, 400)

  await forget('zu')
  Deno.env.delete('STREAMING_AVAILABILITY_KEY')
  assertEquals(await callGuide({ action: 'charts', region: 'ZU' }, token), { status: 200, body: { charts: [] } })
  assertEquals(await callGuide({ action: 'links', region: 'zu', showID: 95396 }, token), { status: 200, body: { links: [] } })

  Deno.env.set('STREAMING_AVAILABILITY_KEY', 'test-key')
  await withFetch(streamingAPI([]), async () => {
    const answer = await callGuide({ action: 'charts', region: 'zu' }, token)
    assertEquals(answer.body.charts[0].top[0].title, 'Severance')
  })
  Deno.env.delete('STREAMING_AVAILABILITY_KEY')
  await forget('zu')
  await admin.auth.admin.deleteUser(id)
})
