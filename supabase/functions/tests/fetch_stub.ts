// Lets a test answer some of a function's outgoing requests itself and passes every other request through.

export type Answer = (request: Request) => Response | undefined

export async function withFetch(answer: Answer, run: () => Promise<void>): Promise<void> {
  const realFetch = globalThis.fetch
  globalThis.fetch = async (input: RequestInfo | URL, init?: RequestInit) => {
    const request = new Request(input, init)
    return answer(request.clone()) ?? (await realFetch(request))
  }
  try {
    await run()
  } finally {
    globalThis.fetch = realFetch
  }
}

/** Fails Supabase requests to a path with a server error, the way PostgREST and GoTrue report one. */
export function failing(method: string, path: string | RegExp): Answer {
  return (request) => {
    const { pathname } = new URL(request.url)
    const matches = typeof path === 'string' ? pathname.startsWith(path) : path.test(pathname)
    if (request.method !== method || !matches) return undefined
    return Response.json({ code: 'XX000', message: 'Injected failure', msg: 'Injected failure' }, { status: 500 })
  }
}
