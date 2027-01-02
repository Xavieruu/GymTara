// All current commands fit in 300 bytes. Bound the actual stream even if the
// client omits Content-Length or sends a chunked request.
const maxBytes = 2048;

export async function readCommand(req: Request): Promise<Record<string, unknown> | null> {
  if (!req.body) return null;
  const reader = req.body.getReader();
  const bytes = new Uint8Array(maxBytes);
  let size = 0;
  const timeout = AbortSignal.timeout(8000);
  const cancel = () => { void reader.cancel().catch(() => {}); };
  timeout.addEventListener("abort", cancel, { once: true });
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (timeout.aborted) return null;
      if (done) break;
      if (size + value.length > maxBytes) {
        cancel();
        return null;
      }
      bytes.set(value, size);
      size += value.length;
    }
    const command = JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(bytes.subarray(0, size)));
    return command && typeof command === "object" && !Array.isArray(command) ? command : null;
  } catch {
    return null;
  } finally {
    timeout.removeEventListener("abort", cancel);
    reader.releaseLock();
  }
}

// Never include user input, bearer tokens, provider responses or raw exceptions.
export function failureOptions(operation: string, status: number, headers = {}) {
  if (status >= 500) console.error(JSON.stringify({ operation, status }));
  return {
    status,
    headers: {
      ...headers,
      "Cache-Control": "no-store",
      ...(status === 429 ? { "Retry-After": "60" } : {}),
    },
  };
}
