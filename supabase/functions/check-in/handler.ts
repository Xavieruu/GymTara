const uuid = /^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i;
type Config = {url?: string; anon?: string; service?: string};

export async function checkIn(req: Request, {url, anon, service}: Config) {
  const error = (status: number) => Response.json({ok:false,status:"unavailable"}, {status});
  if (req.method !== "POST") return error(405);
  const Authorization = req.headers.get("Authorization");
  if (!Authorization?.startsWith("Bearer ")) return error(401);
  const body = await req.json().catch(() => null);
  if (typeof body?.gym_id !== "string" || !uuid.test(body.gym_id) ||
      typeof body.tag_id !== "string" || !uuid.test(body.tag_id) ||
      typeof body.token !== "string" || !/^[a-zA-Z0-9_-]{32,128}$/.test(body.token) ||
      !["nfc","qr"].includes(body.source) || Object.keys(body).length !== 4) return error(400);
  if (!url || !anon || !service) return error(503);

  try {
    const signal = AbortSignal.timeout(8000);
    const auth = await fetch(url + "/auth/v1/user", {
      headers: {apikey:anon, Authorization}, signal, redirect:"error",
    });
    if (!auth.ok) return error(auth.status >= 500 ? 502 : 401);
    const person = (await auth.json()).id;
    if (typeof person !== "string" || !uuid.test(person)) return error(401);
    const hash = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(body.token));
    const digest = Array.from(new Uint8Array(hash), b => b.toString(16).padStart(2,"0")).join("");
    const result = await fetch(url + "/rest/v1/rpc/perform_check_in", {
      method: "POST", signal, redirect:"error",
      headers: {apikey:service, Authorization:"Bearer " + service, "Content-Type":"application/json"},
      body: JSON.stringify({person,club:body.gym_id,tag:body.tag_id,digest,method:body.source}),
    });
    if (!result.ok) return error(502);
    const entry = await result.json();
    if (entry.status === "rate_limited") {
      return Response.json(entry, {status:429, headers:{"Cache-Control":"no-store","Retry-After":"60"}});
    }
    return Response.json(entry, {headers:{"Cache-Control":"no-store"}});
  } catch {
    return error(502);
  }
}
