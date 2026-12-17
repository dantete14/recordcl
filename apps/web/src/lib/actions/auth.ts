"use server";
import { headers } from "next/headers";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export type AuthState = { error?: string; info?: string } | undefined;

/** Traduce errores de Supabase Auth a mensajes humanos. */
function human(msg: string): string {
  const m = msg.toLowerCase();
  if (m.includes("invalid login")) return "El email o la contraseña no coinciden.";
  if (m.includes("email not confirmed")) return "Aún no confirmas tu email. Revisa tu bandeja de entrada.";
  if (m.includes("already registered")) return "Ya existe una cuenta con ese email. Intenta ingresar.";
  if (m.includes("password")) return "La contraseña debe tener al menos 8 caracteres.";
  if (m.includes("rate limit")) return "Demasiados intentos. Espera unos minutos y vuelve a probar.";
  return "No pudimos completar la acción. Inténtalo de nuevo.";
}

function safeNext(v: FormDataEntryValue | null): string {
  const s = typeof v === "string" ? v : "";
  return s.startsWith("/") && !s.startsWith("//") ? s : "/perfil";
}

export async function signIn(_: AuthState, form: FormData): Promise<AuthState> {
  const supabase = await createClient();
  const { error } = await supabase.auth.signInWithPassword({
    email: String(form.get("email") ?? "").trim(),
    password: String(form.get("password") ?? ""),
  });
  if (error) return { error: human(error.message) };
  redirect(safeNext(form.get("volver")));
}

export async function signUp(_: AuthState, form: FormData): Promise<AuthState> {
  const name = String(form.get("full_name") ?? "").trim();
  const password = String(form.get("password") ?? "");
  if (name.length < 3) return { error: "Escribe tu nombre completo." };
  if (password.length < 8) return { error: "La contraseña debe tener al menos 8 caracteres." };
  if (form.get("consent") !== "on") return { error: "Debes aceptar los términos y la política de privacidad para crear tu cuenta." };
  const h = await headers();
  const origin = `${h.get("x-forwarded-proto") ?? "http"}://${h.get("host")}`;
  const supabase = await createClient();
  const { data, error } = await supabase.auth.signUp({
    email: String(form.get("email") ?? "").trim(),
    password,
    options: {
      data: { full_name: name, consent_at: new Date().toISOString() },
      emailRedirectTo: `${origin}/auth/callback?next=/perfil`,
    },
  });
  if (error) return { error: human(error.message) };
  if (!data.session) return { info: "¡Listo! Te enviamos un email para confirmar tu cuenta. Ábrelo y vuelve aquí." };
  redirect("/perfil");
}

export async function signOut() {
  const supabase = await createClient();
  await supabase.auth.signOut();
  redirect("/");
}
