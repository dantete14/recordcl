import { DISCIPLINES, LEVELS, formatRecord, formatVerification, winRate } from "@recordcl/domain";
import { Badge } from "@/components/ui/badge";
import type { FeaturedFighter } from "@/lib/queries";

/** "Carta de peleador" compacta. */
export function FighterCard({ f }: { f: FeaturedFighter }) {
  const d = DISCIPLINES[f.discipline];
  return (
    <article className="relative overflow-hidden rounded-2xl border border-line bg-gradient-to-br from-surface-2 to-surface p-4">
      <div className="absolute inset-y-0 left-0 w-1 bg-gradient-to-b from-red to-blue" aria-hidden />
      <div className="flex items-start justify-between gap-2">
        <div className="min-w-0">
          <h3 className="truncate font-semibold">{f.full_name}</h3>
          {f.nickname && <p className="truncate text-sm text-gold">“{f.nickname}”</p>}
        </div>
        {f.verification_level === "identidad" && <Badge tone="blue" title="Identidad verificada">🔵 Verificado</Badge>}
      </div>
      <p className="mt-3 font-display text-4xl leading-none">{formatRecord(f)}</p>
      <p className="mt-1 text-xs text-muted">{formatVerification(f)}</p>
      <div className="mt-3 flex flex-wrap gap-1.5">
        <Badge>{d.icon} {d.label}</Badge>
        <Badge tone={f.level === "profesional" ? "gold" : "neutral"}>{LEVELS[f.level]}</Badge>
        <Badge>{winRate(f)}% victorias</Badge>
        {f.ko_wins > 0 && <Badge tone="red">{f.ko_wins} KO/TKO</Badge>}
      </div>
    </article>
  );
}
