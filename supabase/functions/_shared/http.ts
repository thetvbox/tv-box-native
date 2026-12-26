// Requests and answers every function shares.

export function jsonResponse(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })
}

/** Serves a function that only answers POST requests; anything thrown is logged and answered as a passing failure. */
export function servePost(handler: (req: Request) => Promise<Response>): void {
  Deno.serve(async (req) => {
    if (req.method !== 'POST') return jsonResponse({ error: 'Method not allowed' }, 405)
    try {
      return await handler(req)
    } catch (error) {
      console.error('Unhandled failure', error)
      return jsonResponse({ error: 'Something went wrong. Try again.' }, 500)
    }
  })
}

export async function readJson(req: Request): Promise<Record<string, unknown> | null> {
  try {
    const body = await req.json()
    return body && typeof body === 'object' ? (body as Record<string, unknown>) : null
  } catch {
    return null
  }
}

export function bearerToken(req: Request): string | null {
  const match = /^Bearer\s+(.+)$/i.exec(req.headers.get('authorization') ?? '')
  return match ? match[1].trim() : null
}

/** The caller's address: Cloudflare's own cf-connecting-ip when hosted, else the first forwarded hop on the local stack. */
export function callerAddress(req: Request): string {
  return req.headers.get('cf-connecting-ip')?.trim() || req.headers.get('x-forwarded-for')?.split(',')[0].trim() || 'unknown'
}
