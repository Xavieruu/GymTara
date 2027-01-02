import { failureOptions, readCommand } from "./request.ts";

const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Cache-Control": "no-store",
};
const uuid = /^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i;

export async function staffRequest(
  req: Request,
  operation: "get_member_detail" | "record_cash",
  url?: string,
  key?: string,
) {
  const fail = (status: number) => Response.json({ error: "Request failed" }, failureOptions(operation, status, headers));
  if (req.method === "OPTIONS") return new Response(null, { headers });
  if (req.method !== "POST") return fail(405);
  const Authorization = req.headers.get("authorization");
  if (!Authorization?.startsWith("Bearer ")) return fail(401);
  if (!url || !key) return fail(503);
  const data = await readCommand(req);
  const cash = operation === "record_cash";
  if (typeof data?.target !== "string" || !uuid.test(data.target) ||
      Object.keys(data).length !== (cash ? 2 : 1) ||
      (cash && (typeof data.confirmation !== "string" || !/^[a-f0-9]{64}$/.test(data.confirmation)))) {
    return fail(400);
  }
  // PostgREST validates the caller JWT. Never substitute a service credential.
  try {
    const result = await fetch(url + "/rest/v1/rpc/" + operation, {
      method: "POST", redirect: "error", signal: AbortSignal.timeout(8000),
      headers: { apikey: key, Authorization, "Content-Type": "application/json" },
      body: JSON.stringify(data),
    });
    if (!result.ok) return fail(result.status);
    return Response.json(await result.json(), { headers });
  } catch {
    return fail(502);
  }
}
