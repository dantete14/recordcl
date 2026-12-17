"use client";
import { useRouter } from "next/navigation";
import { useTransition } from "react";

export type Mode = { value: string; label: string };

/** Selector "Modo Peleador / Gimnasio / Organizador" según los roles activos. */
export function ModeSwitcher({ modes, current }: { modes: Mode[]; current: string }) {
  const router = useRouter();
  const [pending, start] = useTransition();
  if (modes.length <= 1) return null;
  return (
    <label className="flex items-center gap-2 text-sm">
      <span className="sr-only">Modo</span>
      <select
        value={current}
        disabled={pending}
        onChange={(e) => {
          document.cookie = `modo=${e.target.value}; path=/; max-age=31536000; samesite=lax`;
          start(() => router.refresh());
        }}
        className="tap rounded-lg border border-line bg-surface-2 px-2 text-fg"
      >
        {modes.map((m) => (
          <option key={m.value} value={m.value}>{m.label}</option>
        ))}
      </select>
    </label>
  );
}
