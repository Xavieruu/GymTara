import { readCommand } from "../_shared/request.ts";

// Phase 0 only. No membership decision or production attendance.
const uuid = /^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i;

Deno.serve(async (req) => {
  const url = Deno.env.get("SUPABASE_URL");
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (Deno.env.get("GYMTARA_LOCAL_SPIKE") !== "1" || !url || !key ||
      new URL(url).protocol !== "http:") {
    return new Response(null, { status: 404 });
  }
  if (req.method !== "POST") return new Response(null, { status: 405 });
  const data = await readCommand(req);
  if (typeof data?.gym_id !== "string" || typeof data.tag_id !== "string" ||
      !uuid.test(data.gym_id) || !uuid.test(data.tag_id) ||
      Object.keys(data).length !== 2) {
    return new Response(null, { status: 400 });
  }
  const result = await fetch(url + "/rest/v1/rpc/record_spike", {
    method: "POST",
    headers: {
      apikey: key,
      Authorization: "Bearer " + key,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(data),
  });
  if (!result.ok) return new Response(null, { status: 502 });
  return Response.json({ receipt: await result.json() }, { status: 201 });
});
