import { staffRequest } from "../_shared/staff.ts";

Deno.serve((req) => staffRequest(
  req, "record_cash", Deno.env.get("SUPABASE_URL"), Deno.env.get("SUPABASE_ANON_KEY"),
));
