import "server-only";
import { createClient } from "@supabase/supabase-js";
import { SUPABASE_KEY, SUPABASE_URL } from "./env";

/**
 * Cliente anónimo SIN cookies, para datos públicos que se pueden cachear con "use cache".
 * Ve exactamente lo que ve un visitante sin cuenta (RLS de "anon").
 */
export function publicClient() {
  return createClient(SUPABASE_URL, SUPABASE_KEY, { auth: { persistSession: false } });
}
