// Reads the Streaming Availability API for charts and links to streaming apps, from a cache kept within its monthly allowance.

import type { SupabaseClient } from '@supabase/supabase-js'

/** The services whose own top lists the API carries, in the order the app offers them. */
export const CHART_SERVICES = [
  { id: 'netflix', name: 'Netflix' },
  { id: 'prime', name: 'Prime Video' },
  { id: 'disney', name: 'Disney+' },
  { id: 'hbo', name: 'HBO Max' },
  { id: 'apple', name: 'Apple TV' },
] as const

const HOUR_MS = 60 * 60 * 1000
const DAY_MS = 24 * HOUR_MS
/** At most once a day, and less often once more countries ask than the allowance covers daily. */
const CHARTS_TTL_MS = DAY_MS
/** A country whose charts were read this lately is one people are using. */
const IN_USE_MS = 10 * DAY_MS
/** How many days' worth of chart calls may be spent ahead of an even pace through the month. */
const HEAD_START_DAYS = 3
/** How long after a day ends in UTC it's over for everyone in the Americas too. */
const LAST_MIDNIGHT_MS = 12 * HOUR_MS
/** How long the API is left alone after it fails, so an outage doesn't spend the month. */
const FAILED_HOLD_MS = HOUR_MS
/** How long it's left alone about a country it turned down and has never answered for. */
const REFUSED_HOLD_MS = 30 * 24 * HOUR_MS
/** Links to a show in its app rarely change, so they're kept a month. */
const LINKS_TTL_MS = 30 * 24 * HOUR_MS
/** How long one request holds a region's refresh before another may try, in case it never finishes. */
const CLAIM_HOLD = '5 minutes'
/** Calls a month each kind may spend, together under the free plan's 1,000 with room to spare. */
export const MONTHLY_CALLS = { charts: 550, links: 350 } as const
/** Fresh reads one login may cause in a day, so nobody uses up everyone's month. */
export const DAILY_READS = { charts: 3, links: 25 } as const
/** Calls one refresh of a region's charts costs: a top list per service, then arrivals and departures for all of them at once. */
export const CHART_REFRESH_CALLS = CHART_SERVICES.length + 2
const TOP_LIMIT = 10
const CHANGES_LIMIT = 12
/** Ways to watch that come with a subscription or cost nothing; renting and buying are left out. */
const WATCH_TYPES = new Set(['subscription', 'free', 'addon'])

const OWN_BASE = 'https://api.movieofthenight.com/v4'
const RAPID_BASE = 'https://streaming-availability.p.rapidapi.com'
const RAPID_HOST = 'streaming-availability.p.rapidapi.com'

export type ChartShow = { tmdbId: number; title: string; date?: string }
export type ServiceChart = { service: string; name: string; top: ChartShow[]; arriving: ChartShow[]; leaving: ChartShow[] }
export type WatchLink = { service: string; name: string; link: string; videoLink?: string }
export type Access = { base: string; headers: Record<string, string> }

type ApiShow = { tmdbId?: unknown; title?: unknown; streamingOptions?: Record<string, ApiOption[]> }
type ApiOption = { service?: { id?: unknown; name?: unknown }; type?: unknown; link?: unknown; videoLink?: unknown }
type ApiChange = { showId?: unknown; timestamp?: unknown; service?: { id?: unknown } }
type ApiChanges = { changes?: ApiChange[]; shows?: Record<string, ApiShow> }

/** How to reach the API: with a key from Movie of the Night, or one from RapidAPI; null until either secret is set. */
export function apiAccess(get: (name: string) => string | undefined = (name) => Deno.env.get(name)): Access | null {
  const own = get('STREAMING_AVAILABILITY_KEY')
  if (own) return { base: OWN_BASE, headers: { 'X-API-Key': own } }
  const rapid = get('STREAMING_AVAILABILITY_RAPIDAPI_KEY')
  if (rapid) return { base: RAPID_BASE, headers: { 'X-RapidAPI-Key': rapid, 'X-RapidAPI-Host': RAPID_HOST } }
  return null
}

/** TMDB's number for a series from the API's "tv/1396", or null for a movie or anything else. */
export function tmdbShowID(value: unknown): number | null {
  if (typeof value !== 'string') return null
  const match = /^tv\/(\d+)$/.exec(value)
  return match ? Number(match[1]) : null
}

/** The calendar day of a Unix timestamp, such as "2026-12-05", or nothing when the date isn't known. */
export function dayOf(timestamp: unknown): string | undefined {
  return typeof timestamp === 'number' ? new Date(timestamp * 1000).toISOString().slice(0, 10) : undefined
}

/** The series of a top list, in its order. */
export function topShows(answer: unknown): ChartShow[] {
  if (!Array.isArray(answer)) return []
  return unique((answer as ApiShow[]).map((show) => chartShow(show))).slice(0, TOP_LIMIT)
}

/** The series a page of changes names, in the page's order, each dated by its change; only one service's when one is given. */
export function changedShows(answer: unknown, service?: string): ChartShow[] {
  const { changes = [], shows = {} } = (answer ?? {}) as ApiChanges
  return unique(
    changes
      .filter((change) => !service || change.service?.id === service)
      .map((change) => chartShow(shows[String(change.showId)], dayOf(change.timestamp))),
  ).slice(0, CHANGES_LIMIT)
}

/** The ways to watch a show in a region with a subscription or for free, one per service, preferring a link straight to the video. */
export function watchLinks(show: unknown, region: string): WatchLink[] {
  const options = ((show ?? {}) as ApiShow).streamingOptions?.[region] ?? []
  const byService = new Map<string, WatchLink>()
  for (const option of options) {
    const service = option.service
    if (!WATCH_TYPES.has(String(option.type)) || typeof service?.id !== 'string' || typeof option.link !== 'string') continue
    const link: WatchLink = { service: service.id, name: String(service.name ?? service.id), link: option.link }
    if (typeof option.videoLink === 'string') link.videoLink = option.videoLink
    const kept = byService.get(service.id)
    if (!kept || (!kept.videoLink && link.videoLink)) byService.set(service.id, link)
  }
  return [...byService.values()]
}

function chartShow(show: ApiShow | undefined, date?: string): ChartShow | null {
  const tmdbId = tmdbShowID(show?.tmdbId)
  if (tmdbId === null || typeof show?.title !== 'string') return null
  return date ? { tmdbId, title: show.title, date } : { tmdbId, title: show.title }
}

function unique(shows: (ChartShow | null)[]): ChartShow[] {
  const seen = new Set<number>()
  return shows.filter((show): show is ChartShow => show !== null && !seen.has(show.tmdbId) && !!seen.add(show.tmdbId))
}

/** The API turning a request down, as it does for a country it doesn't cover, so asking again soon would only waste a call. */
class Refused extends Error {}

/** One answer from the API, or null when it has nothing under that path. */
async function getJSON(access: Access, path: string, params: Record<string, string>): Promise<unknown> {
  const url = new URL(access.base + path)
  for (const [name, value] of Object.entries(params)) url.searchParams.set(name, value)
  const response = await fetch(url, { headers: access.headers })
  if (response.status === 404) return null
  if (response.ok) return await response.json()
  const problem = `Streaming Availability answered ${response.status} for ${path}`
  throw response.status === 400 ? new Refused(problem) : new Error(problem)
}

/** Every service's chart, read fresh in CHART_REFRESH_CALLS calls; failed lists are left empty, but no top list at all is an error. */
export async function fetchCharts(access: Access, region: string, now: number): Promise<ServiceChart[]> {
  const series = { country: region, show_type: 'series' }
  const changes = { ...series, item_type: 'show', catalogs: CHART_SERVICES.map((service) => service.id).join(',') }
  let refused = false
  const read = (path: string, params: Record<string, string>) =>
    getJSON(access, path, params).then((answer) => ({ answer })).catch((error) => {
      console.error('Streaming Availability read failed', path, params, error)
      refused ||= error instanceof Refused
      return null
    })
  const [tops, arriving, leaving] = await Promise.all([
    Promise.all(CHART_SERVICES.map((service) => read('/shows/top', { ...series, service: service.id }))),
    read('/changes', { ...changes, change_type: 'new', order_direction: 'desc' }),
    read('/changes', { ...changes, change_type: 'expiring', from: String(Math.floor(now / 1000)), order_direction: 'asc' }),
  ])
  if (tops.every((top) => top === null)) {
    const problem = 'No service answered with its top shows'
    throw refused ? new Refused(problem) : new Error(problem)
  }
  return CHART_SERVICES.map((service, index) => ({
    service: service.id,
    name: service.name,
    top: topShows(tops[index]?.answer),
    arriving: changedShows(arriving?.answer, service.id),
    leaving: changedShows(leaving?.answer, service.id),
  }))
}

/** The charts without shows whose last day has passed, which a chart kept for a few days would still call leaving. */
export function withoutDeparted(charts: ServiceChart[], now = Date.now()): ServiceChart[] {
  const today = new Date(now - LAST_MIDNIGHT_MS).toISOString().slice(0, 10)
  return charts.map((chart) => ({ ...chart, leaving: chart.leaving.filter((show) => !show.date || show.date >= today) }))
}

/** The first moment of a time's month in UTC, and of the month after. */
function monthOf(now: number): { start: number; end: number } {
  const date = new Date(now)
  const [year, month] = [date.getUTCFullYear(), date.getUTCMonth()]
  return { start: Date.UTC(year, month), end: Date.UTC(year, month + 1) }
}

/** How old charts get before they're read again, so this many countries share the month's allowance evenly. */
export function chartsAge(countries: number, now: number): number {
  const { start, end } = monthOf(now)
  return Math.max(CHARTS_TTL_MS, Math.ceil((countries * CHART_REFRESH_CALLS * (end - start)) / MONTHLY_CALLS.charts))
}

/** The chart calls that may be spent by now, so a rush of new countries can't use up the month early. */
export function pacedChartCalls(now: number): number {
  const { start, end } = monthOf(now)
  const share = (now - start + HEAD_START_DAYS * DAY_MS) / (end - start)
  return Math.min(MONTHLY_CALLS.charts, Math.floor(MONTHLY_CALLS.charts * share))
}

/** How many countries' charts people are using. */
async function countriesInUse(admin: SupabaseClient, now: number): Promise<number> {
  const since = new Date(now - IN_USE_MS).toISOString()
  const { count } = await admin.from('streaming_charts').select('region', { count: 'exact', head: true }).gt('fetched_at', since)
  return count ?? 0
}

/** Whether another refresh keeps to the month's pace, asked before it counts against a login's own limit. */
async function onPace(admin: SupabaseClient, now: number): Promise<boolean> {
  const month = new Date(monthOf(now).start).toISOString().slice(0, 10)
  const { data } = await admin.from('streaming_api_usage').select('calls').eq('month', month).eq('kind', 'charts').maybeSingle()
  return (data?.calls ?? 0) + CHART_REFRESH_CALLS <= pacedChartCalls(now)
}

/** Counts calls against this month's allowance for a kind; false, and nothing spent, once they would go over it. */
export async function spend(admin: SupabaseClient, kind: keyof typeof MONTHLY_CALLS, calls: number): Promise<boolean> {
  const { data, error } = await admin.rpc('spend_streaming_calls', { p_kind: kind, p_calls: calls, p_limit: MONTHLY_CALLS[kind] })
  if (error) console.error('Streaming API allowance check failed', error)
  return data === true
}

/** Whether this login may cause another fresh read today; cached answers never count. */
async function mayRead(admin: SupabaseClient, kind: keyof typeof DAILY_READS, login: string): Promise<boolean> {
  const { data, error } = await admin.rpc('spend_attempt', { p_kind: `streaming-${kind}`, p_key: login, p_limit: DAILY_READS[kind] })
  if (error) console.error('Streaming read limit check failed', error)
  return data === true
}

/** The region's charts from the cache, refreshed once old enough by the first request to claim it; otherwise whatever was cached. */
export async function charts(
  admin: SupabaseClient,
  login: string,
  region: string,
  access: Access | null,
  now = Date.now(),
): Promise<ServiceChart[]> {
  const { data } = await admin.from('streaming_charts').select('charts, fetched_at').eq('region', region).maybeSingle()
  const cached = (data?.charts ?? []) as ServiceChart[]
  const age = data ? now - Date.parse(data.fetched_at) : Infinity
  if (!access || age < CHARTS_TTL_MS) return cached
  const oldest = chartsAge(await countriesInUse(admin, now), now)
  if (age < oldest) return cached
  const staleBefore = new Date(now - oldest).toISOString()
  const { data: claimed } = await admin.rpc('claim_streaming_charts', { p_region: region, p_stale_before: staleBefore, p_hold: CLAIM_HOLD })
  if (claimed !== true) return cached
  const holdUntil = (time: string | null) => admin.from('streaming_charts').update({ claimed_until: time }).eq('region', region)
  const allowed = await onPace(admin, now) && await mayRead(admin, 'charts', login) && await spend(admin, 'charts', CHART_REFRESH_CALLS)
  if (!allowed) {
    await holdUntil(null)
    return cached
  }
  try {
    const fresh = await fetchCharts(access, region, now)
    const row = { region, charts: fresh, fetched_at: new Date(now).toISOString(), claimed_until: null }
    const { error } = await admin.from('streaming_charts').upsert(row)
    if (error) console.error('Charts cache write failed', error)
    return fresh
  } catch (error) {
    console.error('Charts refresh failed', error)
    const hold = error instanceof Refused && cached.length === 0 ? REFUSED_HOLD_MS : FAILED_HOLD_MS
    await holdUntil(new Date(now + hold).toISOString())
    return cached
  }
}

/** A show's watch links from the cache, read again when a month old if the allowance has room; otherwise whatever was cached. */
export async function links(
  admin: SupabaseClient,
  login: string,
  showID: number,
  region: string,
  access: Access | null,
  now = Date.now(),
): Promise<WatchLink[]> {
  const { data } = await admin.from('show_watch_links').select('links, fetched_at').eq('region', region).eq('show_id', showID).maybeSingle()
  const cached = (data?.links ?? []) as WatchLink[]
  if (!access || (data && now - Date.parse(data.fetched_at) < LINKS_TTL_MS)) return cached
  if (!(await mayRead(admin, 'links', login)) || !(await spend(admin, 'links', 1))) return cached
  try {
    const answer = await getJSON(access, `/shows/tv/${showID}`, { country: region }).catch((error) => {
      // Turned down with nothing kept, the show has no links there; that's remembered like any other answer.
      if (error instanceof Refused && !data) return null
      throw error
    })
    const fresh = watchLinks(answer, region)
    const row = { region, show_id: showID, links: fresh, fetched_at: new Date(now).toISOString() }
    const { error } = await admin.from('show_watch_links').upsert(row)
    if (error) console.error('Watch links cache write failed', error)
    return fresh
  } catch (error) {
    console.error('Watch links read failed', error)
    return cached
  }
}
