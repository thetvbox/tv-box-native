// Reads the Streaming Availability API (Movie of the Night) for the streaming-guide Edge Function: each service's official top
// shows, what just arrived and what is leaving, and the links that open a show in its streaming app, cached in the database.

import type { SupabaseClient } from 'jsr:@supabase/supabase-js@2'

/** The services whose own top lists the API carries, in the order the app offers them. */
export const CHART_SERVICES = [
  { id: 'netflix', name: 'Netflix' },
  { id: 'prime', name: 'Prime Video' },
  { id: 'disney', name: 'Disney+' },
  { id: 'hbo', name: 'HBO Max' },
  { id: 'apple', name: 'Apple TV' },
] as const

const HOUR_MS = 60 * 60 * 1000
const CHARTS_TTL_MS = 24 * HOUR_MS
const LINKS_TTL_MS = 7 * 24 * HOUR_MS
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
type ApiChange = { showId?: unknown; timestamp?: unknown }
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

/** The series a page of changes names, in the page's order, each dated by its change. */
export function changedShows(answer: unknown): ChartShow[] {
  const { changes = [], shows = {} } = (answer ?? {}) as ApiChanges
  return unique(changes.map((change) => chartShow(shows[String(change.showId)], dayOf(change.timestamp)))).slice(0, CHANGES_LIMIT)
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

/** One answer from the API, or null when it has nothing under that path. */
async function getJSON(access: Access, path: string, params: Record<string, string>): Promise<unknown> {
  const url = new URL(access.base + path)
  for (const [name, value] of Object.entries(params)) url.searchParams.set(name, value)
  const response = await fetch(url, { headers: access.headers })
  if (response.status === 404) return null
  if (!response.ok) throw new Error(`Streaming Availability answered ${response.status} for ${path}`)
  return await response.json()
}

/** Every service's chart, read fresh; a list that fails is left empty, but a refresh where every top list failed is an error. */
export async function fetchCharts(access: Access, region: string, now: number): Promise<ServiceChart[]> {
  const series = { country: region, show_type: 'series' }
  const changes = { ...series, item_type: 'show' }
  const read = (path: string, params: Record<string, string>, pick: (answer: unknown) => ChartShow[]) =>
    getJSON(access, path, params).then(pick).catch((error) => {
      console.error('Streaming Availability read failed', path, params, error)
      return null
    })
  const charts = await Promise.all(CHART_SERVICES.map(async (service) => {
    const [top, arriving, leaving] = await Promise.all([
      read('/shows/top', { ...series, service: service.id }, topShows),
      read('/changes', { ...changes, catalogs: service.id, change_type: 'new', order_direction: 'desc' }, changedShows),
      read(
        '/changes',
        { ...changes, catalogs: service.id, change_type: 'expiring', from: String(Math.floor(now / 1000)), order_direction: 'asc' },
        changedShows,
      ),
    ])
    return { chart: { service: service.id, name: service.name, top: top ?? [], arriving: arriving ?? [], leaving: leaving ?? [] }, read: top }
  }))
  if (charts.every((chart) => chart.read === null)) throw new Error('No service answered with its top shows')
  return charts.map((chart) => chart.chart)
}

/** The region's charts from the cache, refreshed when a day old; with no key, or when the refresh fails, whatever was cached. */
export async function charts(admin: SupabaseClient, region: string, access: Access | null, now = Date.now()): Promise<ServiceChart[]> {
  const { data } = await admin.from('streaming_charts').select('charts, fetched_at').eq('region', region).maybeSingle()
  const cached = (data?.charts ?? []) as ServiceChart[]
  if (!access || (data && now - Date.parse(data.fetched_at) < CHARTS_TTL_MS)) return cached
  try {
    const fresh = await fetchCharts(access, region, now)
    const { error } = await admin.from('streaming_charts').upsert({ region, charts: fresh, fetched_at: new Date(now).toISOString() })
    if (error) console.error('Charts cache write failed', error)
    return fresh
  } catch (error) {
    console.error('Charts refresh failed', error)
    return cached
  }
}

/** A show's watch links from the cache, read again when a week old; with no key, or when the read fails, whatever was cached. */
export async function links(
  admin: SupabaseClient,
  showID: number,
  region: string,
  access: Access | null,
  now = Date.now(),
): Promise<WatchLink[]> {
  const { data } = await admin.from('show_watch_links').select('links, fetched_at').eq('region', region).eq('show_id', showID).maybeSingle()
  const cached = (data?.links ?? []) as WatchLink[]
  if (!access || (data && now - Date.parse(data.fetched_at) < LINKS_TTL_MS)) return cached
  try {
    const fresh = watchLinks(await getJSON(access, `/shows/tv/${showID}`, { country: region }), region)
    const row = { region, show_id: showID, links: fresh, fetched_at: new Date(now).toISOString() }
    const { error } = await admin.from('show_watch_links').upsert(row)
    if (error) console.error('Watch links cache write failed', error)
    return fresh
  } catch (error) {
    console.error('Watch links read failed', error)
    return cached
  }
}
