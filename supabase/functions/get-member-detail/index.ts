import { staffRequest } from "../_shared/staff.ts";

Deno.serve((req) => staffRequest(
  req, "get_member_detail", Deno.env.get("SUPABASE_URL"), Deno.env.get("SUPABASE_ANON_KEY"),
));
