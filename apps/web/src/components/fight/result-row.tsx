import { DISCIPLINES, RESULT_METHODS, formatDate, type ResultMethod } from "@recordcl/domain";
import { Badge } from "@/components/ui/badge";
import { cn } from "@/lib/utils";
import type { RecentResult } from "@/lib/queries";

const OUTCOME_LABEL: Record<string, string> = { empate: "Empate", sin_decision: "Sin decisión (NC)", wo: "W.O." };

export function ResultRow({ r }: { r: RecentResult }) {
  const won = (c: "rojo" | "azul") => r.outcome === "victoria" && r.winner === c;
  const how = r.outcome === "victoria" && r.method
    ? `${RESULT_METHODS[r.method as ResultMethod]}${r.end_round ? ` · R${r.end_round}` : ""}`
    : OUTCOME_LABEL[r.outcome] ?? r.outcome;
  return (
    <li className="rounded-xl border border-line bg-surface p-3">
      <div className="mb-2 flex flex-wrap items-center gap-1.5 text-xs text-muted">
        <span>{DISCIPLINES[r.discipline].icon} {DISCIPLINES[r.discipline].label}</span>
        <span aria-hidden>·</span>
        <span>{formatDate(`${r.fought_on}T12:00:00-03:00`)}</span>
        {r.event && <><span aria-hidden>·</span><span className="truncate">{r.event.name}</span></>}
        {r.is_title && <Badge tone="gold">🏆 Título</Badge>}
      </div>
      <div className="grid grid-cols-[1fr_auto_1fr] items-center gap-2 text-sm">
        <span className={cn("truncate border-l-4 border-red pl-2", won("rojo") ? "font-bold text-fg" : "text-muted")}>
          {r.red?.name}{won("rojo") && " ✓"}
        </span>
        <span className="text-xs text-muted">vs</span>
        <span className={cn("truncate border-r-4 border-blue pr-2 text-right", won("azul") ? "font-bold text-fg" : "text-muted")}>
          {won("azul") && "✓ "}{r.blue?.name}
        </span>
      </div>
      <p className="mt-2 text-center text-xs font-medium text-gold">{how}</p>
    </li>
  );
}
