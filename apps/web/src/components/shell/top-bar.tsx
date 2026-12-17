import Link from "next/link";
import { Suspense } from "react";
import { Bell } from "lucide-react";
import { cookies } from "next/headers";
import { createClient } from "@/lib/supabase/server";
import { ButtonLink } from "@/components/ui/button";
import { DesktopNav } from "./bottom-nav";
import { ModeSwitcher, type Mode } from "./mode-switcher";

const MODE_BY_ROLE: Record<string, Mode> = {
  peleador: { value: "peleador", label: "Modo Peleador" },
  admin_gimnasio: { value: "gimnasio", label: "Modo Gimnasio" },
  organizador: { value: "organizador", label: "Modo Organizador" },
  moderador: { value: "moderacion", label: "Moderación" },
};

async function UserArea() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) {
    return <ButtonLink href="/ingresar" variant="secondary" className="text-sm">Ingresar</ButtonLink>;
  }
  const { data: roles } = await supabase.from("user_roles").select("role").eq("user_id", user.id);
  const modes: Mode[] = [{ value: "visitante", label: "Modo Espectador" }];
  for (const r of roles ?? []) if (MODE_BY_ROLE[r.role]) modes.push(MODE_BY_ROLE[r.role]!);
  const saved = (await cookies()).get("modo")?.value;
  const current = modes.find((m) => m.value === saved)?.value ?? modes.at(-1)!.value;
  return (
    <div className="flex items-center gap-1">
      <ModeSwitcher modes={modes} current={current} />
      <Link href="/notificaciones" aria-label="Notificaciones" className="tap inline-flex items-center justify-center rounded-lg text-muted hover:text-fg">
        <Bell className="size-5" />
      </Link>
    </div>
  );
}

export function TopBar() {
  return (
    <header className="sticky top-0 z-40 border-b border-line bg-bg/95 pt-[env(safe-area-inset-top)] backdrop-blur">
      <div className="mx-auto flex h-14 max-w-5xl items-center justify-between gap-3 px-4">
        <Link href="/" className="font-display text-2xl leading-none">
          <span className="text-red">Record</span><span className="text-blue">CL</span>
        </Link>
        <DesktopNav />
        <Suspense fallback={<div className="h-11 w-24 animate-pulse rounded-lg bg-surface-2" />}>
          <UserArea />
        </Suspense>
      </div>
    </header>
  );
}
