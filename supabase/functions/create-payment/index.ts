import { createPayment } from "./handler.ts";

Deno.serve((request) => createPayment(request, {
  url: Deno.env.get("SUPABASE_URL"),
  anon: Deno.env.get("SUPABASE_ANON_KEY"),
  service: Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"),
  secret: Deno.env.get("PAYMONGO_SECRET_KEY"),
}));
