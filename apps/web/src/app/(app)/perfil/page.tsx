import { Suspense } from "react";
import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { ROLES, SELF_ASSIGNABLE_ROLES, type Role } from "@recordcl/domain";
import { createClient } from "@/lib/supabase/server";
import { signOut } from "@/lib/actions/auth";
import { toggleRole } from "@/lib/actions/roles";
import { Card, SectionTitle } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";

export const metadata: Metadata = { title: "Mi perfil" };

const ROLE_HELP: Record<Role, { icon: string; text: string }> = {
  peleador: { icon: "🥊", text: "Ten tu ficha deportiva y récord, únete a gimnasios y recibe invitaciones a eventos." },
  entrenador: { icon: "📋", text: "Acompaña a los peleadores de tu gimnasio." },
  admin_gimnasio: { icon: "🏟️", text: "Crea y administra la página de tu gimnasio." },
  organizador: { icon: "🎤", text: "Crea eventos, arma carteleras y carga resultados." },
  oficial: { icon: "🧑‍⚖️", text: "Lo asigna un organizador para un evento." },
  moderador: { icon: "🛡️", text: "Equipo interno de RecordCL." },
};

async function Profile() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/ingresar?volver=/perfil");
  const [{ data: profile }, { data: roles }, { data: person }] = await Promise.all([
    supabase.from("profiles").select("display_name").eq("id", user.id).single(),
    supabase.from("user_roles").select("role").eq("user_id", user.id),
    supabase.from("people").select("full_name, verification_level").eq("user_id", user.id).maybeSingle(),
  ]);
  const active = new Set((roles ?? []).map((r) => r.role as Role));
  const verified = person?.verification_level === "identidad";

  return (
    <div className="grid gap-6">
      <Card className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="font-display text-3xl">{profile?.display_name || user.email}</h1>
          <p className="text-sm text-muted">{user.email}</p>
        </div>
        {verified ? <Badge tone="blue">🔵 Identidad verificada</Badge> : <Badge>⚪ Sin verificar</Badge>}
      </Card>

      <section className="grid gap-3">
        <SectionTitle>¿Qué quieres hacer en RecordCL?</SectionTitle>
        <p className="-mt-2 text-sm text-muted">Puedes activar varios roles. Siempre es una sola cuenta: la tuya.</p>
        <ul className="grid gap-3 sm:grid-cols-2">
          {SELF_ASSIGNABLE_ROLES.map((role) => {
            const on = active.has(role);
            return (
              <li key={role}>
                <form action={toggleRole}>
                  <input type="hidden" name="role" value={role} />
                  <input type="hidden" name="active" value={on ? "1" : "0"} />
                  <button type="submit" aria-pressed={on}
                    className={`tap flex w-full items-start gap-3 rounded-2xl border p-4 text-left transition ${on ? "border-gold bg-gold/10" : "border-line bg-surface hover:bg-surface-2"}`}>
                    <span className="text-3xl" aria-hidden>{ROLE_HELP[role].icon}</span>
                    <span className="grid gap-1">
                      <span className="font-semibold">{ROLES[role]} {on && <span className="text-gold">· Activo</span>}</span>
                      <span className="text-sm text-muted">{ROLE_HELP[role].text}</span>
                    </span>
                  </button>
                </form>
              </li>
            );
          })}
        </ul>
        {[...active].some((r) => !SELF_ASSIGNABLE_ROLES.includes(r)) && (
          <p className="text-sm text-muted">
            Roles asignados: {[...active].filter((r) => !SELF_ASSIGNABLE_ROLES.includes(r)).map((r) => ROLES[r]).join(", ")}
          </p>
        )}
      </section>

      {!verified && (
        <Card className="border-blue/40">
          <h2 className="font-semibold">Verifica tu identidad 🔵</h2>
          <p className="mt-1 text-sm text-muted">
            Para aparecer en búsquedas como peleador o ser invitado a eventos, te pediremos tu RUT y una foto de tu carnet.
            Nunca se muestran públicamente. (Disponible en la próxima fase.)
          </p>
        </Card>
      )}

      <form action={signOut}><Button variant="secondary" type="submit">Cerrar sesión</Button></form>
    </div>
  );
}

export default function ProfilePage() {
  return (
    <Suspense fallback={<div className="h-96 animate-pulse rounded-2xl bg-surface" />}>
      <Profile />
    </Suspense>
  );
}
