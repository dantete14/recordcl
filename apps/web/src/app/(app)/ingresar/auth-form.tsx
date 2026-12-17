"use client";
import { useActionState, useState } from "react";
import { useSearchParams } from "next/navigation";
import { signIn, signUp } from "@/lib/actions/auth";
import { Button } from "@/components/ui/button";
import { cn } from "@/lib/utils";

const input = "tap w-full rounded-xl border border-line bg-surface-2 px-3 text-fg placeholder:text-muted";

export function AuthForm() {
  const params = useSearchParams();
  const [mode, setMode] = useState<"ingreso" | "registro">(params.get("modo") === "registro" ? "registro" : "ingreso");
  const [inState, inAction, inPending] = useActionState(signIn, undefined);
  const [upState, upAction, upPending] = useActionState(signUp, undefined);
  const state = mode === "ingreso" ? inState : upState;
  const linkError = params.get("error") === "enlace" ? "El enlace no es válido o expiró. Vuelve a intentarlo." : undefined;

  return (
    <div className="grid gap-4">
      <div role="tablist" className="grid grid-cols-2 rounded-xl bg-surface-2 p-1">
        {(["ingreso", "registro"] as const).map((m) => (
          <button key={m} role="tab" aria-selected={mode === m} onClick={() => setMode(m)}
            className={cn("tap rounded-lg text-sm font-semibold", mode === m ? "bg-surface text-fg" : "text-muted")}>
            {m === "ingreso" ? "Ingresar" : "Crear cuenta"}
          </button>
        ))}
      </div>

      <form action={mode === "ingreso" ? inAction : upAction} className="grid gap-3">
        <input type="hidden" name="volver" value={params.get("volver") ?? ""} />
        {mode === "registro" && (
          <label className="grid gap-1 text-sm">
            Nombre completo
            <input name="full_name" autoComplete="name" required placeholder="Ej: Camila Rojas Soto" className={input} />
          </label>
        )}
        <label className="grid gap-1 text-sm">
          Email
          <input name="email" type="email" autoComplete="email" required placeholder="tu@email.cl" className={input} />
        </label>
        <label className="grid gap-1 text-sm">
          Contraseña
          <input name="password" type="password" required minLength={8}
            autoComplete={mode === "ingreso" ? "current-password" : "new-password"} placeholder="Mínimo 8 caracteres" className={input} />
        </label>
        {mode === "registro" && (
          <label className="flex items-start gap-2 text-sm text-muted">
            <input type="checkbox" name="consent" className="mt-1 size-5" required />
            <span>Acepto los términos y la política de privacidad. Mi RUT, carnet y datos médicos nunca serán públicos.</span>
          </label>
        )}
        {(state?.error || linkError) && <p role="alert" className="rounded-lg bg-red/15 p-3 text-sm text-red">{state?.error ?? linkError}</p>}
        {state?.info && <p role="status" className="rounded-lg bg-ok/15 p-3 text-sm text-ok">{state.info}</p>}
        <Button type="submit" disabled={inPending || upPending}>
          {mode === "ingreso" ? (inPending ? "Ingresando…" : "Ingresar") : (upPending ? "Creando cuenta…" : "Crear cuenta")}
        </Button>
      </form>
    </div>
  );
}
