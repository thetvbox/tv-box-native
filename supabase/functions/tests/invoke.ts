// Runs an Edge Function's handler in this process, so `deno test --coverage` measures the function code itself.

const handlers = new Map<string, Deno.ServeHandler>()
const origin = 'http://functions.test'

async function handler(name: string): Promise<Deno.ServeHandler> {
  const loaded = handlers.get(name)
  if (loaded) return loaded
  const serve = Deno.serve
  let captured: Deno.ServeHandler | undefined
  Deno.serve = ((handler: Deno.ServeHandler) => {
    captured = handler
    return {} as Deno.HttpServer
  }) as typeof Deno.serve
  try {
    await import(`../${name}/index.ts`)
  } finally {
    Deno.serve = serve
  }
  if (!captured) throw new Error(`${name} never called Deno.serve`)
  handlers.set(name, captured)
  return captured
}

/** Sends one request to a function the way the gateway would hand it over. */
export async function invoke(name: string, init: RequestInit = {}): Promise<Response> {
  const serve = await handler(name)
  return await serve(new Request(`${origin}/${name}`, init), {} as Deno.ServeHandlerInfo<Deno.NetAddr>)
}
