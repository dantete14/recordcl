import type { ReactNode } from "react";

/** Estado vacío didáctico: qué es esto y qué hacer. */
export function EmptyState({ icon, title, children, action }: { icon: ReactNode; title: string; children: ReactNode; action?: ReactNode }) {
  return (
    <div className="flex flex-col items-center gap-3 rounded-2xl border border-dashed border-line p-8 text-center">
      <div className="text-4xl" aria-hidden>{icon}</div>
      <h3 className="font-display text-lg">{title}</h3>
      <p className="max-w-sm text-sm text-muted">{children}</p>
      {action}
    </div>
  );
}
