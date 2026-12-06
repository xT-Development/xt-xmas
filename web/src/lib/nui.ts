// The only module touching the NUI seam: fetchNui, the rpc wrapper and the Lua message listener.
import { isEnvBrowser } from './debug'
import { mockFetch } from './mock'
import type { NuiMessage, Result, RpcMap } from './types'

export async function fetchNui<T = unknown>(action: string, data: unknown = {}): Promise<T> {
  if (isEnvBrowser()) return mockFetch(action, data) as Promise<T>

  const resource = window.GetParentResourceName?.() ?? 'xt-xmas'

  const res = await fetch(`https://${resource}/${action}`, {
    method: 'post',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(data),
  })

  return res.json() as Promise<T>
}

export async function rpc<K extends keyof RpcMap>(name: K, args?: RpcMap[K]['args']): Promise<Result<RpcMap[K]['res']>> {
  try {
    const res = await fetchNui<Result<RpcMap[K]['res']> | null>('rpc', args === undefined ? { name } : { name, args })
    return res ?? { success: false, error: 'error.failed' }
  } catch {
    return { success: false, error: 'error.failed' }
  }
}

export function onNuiMessage(handler: (msg: NuiMessage) => void): () => void {
  const listener = (e: MessageEvent) => {
    if (typeof e.data?.action === 'string') handler({ action: e.data.action, data: e.data.data ?? {} } as NuiMessage)
  }

  window.addEventListener('message', listener)
  return () => window.removeEventListener('message', listener)
}

export const unhandled = (msg: never): void => void msg
