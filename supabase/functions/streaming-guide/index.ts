// What's streaming for the app's Search and show pages: each service's official top shows, arrivals, and departures for a
// region, or the links that open one show in its streaming app. Signed-in members only; answers come from a cache kept
// within the API's monthly allowance.

import { authUserFromToken, bearerToken, jsonResponse, readJson, servePost, serviceClient } from '../_shared/native.ts'
import { apiAccess, charts, links } from '../_shared/streaming_guide.ts'

servePost(async (req) => {
  const admin = serviceClient()
  if (!(await authUserFromToken(admin, bearerToken(req)))) return jsonResponse({ error: "Sign in to see what's streaming." }, 401)

  const body = await readJson(req)
  const region = typeof body?.region === 'string' && /^[A-Za-z]{2}$/.test(body.region) ? body.region.toLowerCase() : null
  if (!region) return jsonResponse({ error: 'region must be a two-letter country code' }, 400)

  if (body?.action === 'charts') return jsonResponse({ charts: await charts(admin, region, apiAccess()) }, 200)
  if (body?.action === 'links') {
    const showID = body.showID
    if (typeof showID !== 'number' || !Number.isInteger(showID) || showID <= 0) {
      return jsonResponse({ error: 'showID must be a TMDB show id' }, 400)
    }
    return jsonResponse({ links: await links(admin, showID, region, apiAccess()) }, 200)
  }
  return jsonResponse({ error: 'action must be charts or links' }, 400)
})
