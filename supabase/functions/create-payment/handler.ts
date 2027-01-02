import { failureOptions, readCommand } from "../_shared/request.ts";

type Config = { url?: string; anon?: string; service?: string; secret?: string };
type Reservation = { id: string; amount: number; name: string; checkout_url?: string };
const uuid = /^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i;
const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Cache-Control": "no-store",
};

function error(status: number, message: string) {
  return Response.json({ error: message }, failureOptions("create-payment", status, headers));
}

function hostedLink(value: unknown): value is string {
  return typeof value === "string" && /^https:\/\/checkout\.paymongo\.com\/[^\s]+$/.test(value);
}

async function startSession(order: Reservation, secret: string) {
  const redirect = "gymtara://payment-return";
  const response = await fetch("https://api.paymongo.com/v2/checkout_sessions", {
    method: "POST",
    redirect: "error",
    signal: AbortSignal.timeout(15000),
    headers: {
      Authorization: "Basic " + btoa(secret + ":"),
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      data: {
        attributes: {
          reference_number: order.id,
          line_items: [{ amount: order.amount, currency: "PHP", quantity: 1, name: order.name }],
          payment_method_types: ["gcash", "paymaya"],
          success_url: redirect,
          cancel_url: redirect,
        },
      },
    }),
  });
  if (!response.ok) throw new Error("Checkout rejected");
  const session = (await response.json()).data;
  const link = session?.attributes?.checkout_url;
  if (session?.attributes?.livemode !== false || !hostedLink(link) ||
      typeof session.id !== "string" || !/^cs_[A-Za-z0-9_-]+$/.test(session.id)) {
    throw new Error("Unexpected checkout response");
  }
  return { session_ref: session.id as string, hosted_url: link };
}

export async function createPayment(req: Request, config: Config): Promise<Response> {
  if (req.method === "OPTIONS") return new Response(null, { headers });
  if (req.method !== "POST") return error(405, "POST required");
  const Authorization = req.headers.get("Authorization");
  if (!Authorization?.startsWith("Bearer ")) return error(401, "Sign in first");
  const input = await readCommand(req);
  if (typeof input?.plan_id !== "string" || !uuid.test(input.plan_id) || Object.keys(input).length !== 1) {
    return error(400, "Expected plan_id only");
  }

  const { url, anon, service, secret } = config;
  if (!url || !anon || !service || !secret || !/^sk_test_[A-Za-z0-9_-]+$/.test(secret)) {
    return error(503, "Sandbox checkout is not configured");
  }
  const rpc = (name: string, params: object) => fetch(url + "/rest/v1/rpc/" + name, {
    method: "POST",
    redirect: "error",
    signal: AbortSignal.timeout(8000),
    headers: { apikey: service, Authorization: "Bearer " + service, "Content-Type": "application/json" },
    body: JSON.stringify(params),
  });

  try {
    const auth = await fetch(url + "/auth/v1/user", {
      headers: { apikey: anon, Authorization }, redirect: "error", signal: AbortSignal.timeout(8000),
    });
    if (auth.status === 429) return error(429, "Wait one minute before trying again");
    if (!auth.ok) return error(auth.status >= 500 ? 502 : 401, "Could not verify account");
    const buyer = (await auth.json()).id;
    if (typeof buyer !== "string" || !uuid.test(buyer)) return error(401, "Sign in first");

    const reserved = await rpc("reserve_checkout", { buyer, requested_plan: input.plan_id });
    if (!reserved.ok) {
      if (reserved.status === 429) return error(429, "Wait one minute before trying again");
      if (reserved.status === 403) return error(403, "Complete onboarding first");
      if (reserved.status === 400 || reserved.status === 409) {
        return error(409, "Refresh membership before starting checkout");
      }
      throw new Error("Reservation failed");
    }
    const order: Reservation = await reserved.json();
    let link = order.checkout_url;
    if (!link) {
      let session;
      try {
        session = await startSession(order, secret);
      } catch {
        // No URL has been released. A crash here is recoverable on a later retry.
        await rpc("set_checkout_result", { payment: order.id, session_ref: null, hosted_url: null });
        return error(502, "Could not start checkout");
      }
      const saved = await rpc("set_checkout_result", { payment: order.id, ...session });
      if (!saved.ok) throw new Error("Could not record checkout");
      link = session.hosted_url;
    }
    if (!hostedLink(link)) throw new Error("Invalid link");
    return Response.json({ payment_id: order.id, checkout_url: link }, { headers });
  } catch {
    return error(502, "Checkout unavailable. Retry to check for an existing session.");
  }
}
