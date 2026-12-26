// What's streaming for Search and show pages: each service's charts for a region, or the links that open one show; members only.

import { authUserFromToken } from '../_shared/accounts.ts'
import { serviceClient } from '../_shared/clients.ts'
import { bearerToken, jsonResponse, readJson, servePost } from '../_shared/http.ts'
import { apiAccess, charts, links } from '../_shared/streaming_guide.ts'

servePost(async (req) => {
  const admin = serviceClient()
  const login = await authUserFromToken(admin, bearerToken(req))
  if (!login) return jsonResponse({ error: "Sign in to see what's streaming." }, 401)

  const body = await readJson(req)
  const region = typeof body?.region === 'string' && /^[A-Za-z]{2}$/.test(body.region) ? body.region.toLowerCase() : null
  if (!region) return jsonResponse({ error: 'region must be a two-letter country code' }, 400)

  if (body?.action === 'charts') return jsonResponse({ charts: await charts(admin, login.id, region, apiAccess()) }, 200)
  if (body?.action === 'links') {
    const showID = body.showID
    if (typeof showID !== 'number' || !Number.isInteger(showID) || showID <= 0) {
      return jsonResponse({ error: 'showID must be a TMDB show id' }, 400)
    }
    return jsonResponse({ links: await links(admin, login.id, showID, region, apiAccess()) }, 200)
  }
  return jsonResponse({ error: 'action must be charts or links' }, 400)
})
