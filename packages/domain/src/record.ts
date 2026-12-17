/** Presentación del récord. El cálculo real vive en la base de datos (fighter_record). */
export type RecordLine = {
  wins: number;
  losses: number;
  draws: number;
  no_contests: number;
  ko_wins: number;
  verified_fights: number;
  declared_fights: number;
};

export const EMPTY_RECORD: RecordLine = {
  wins: 0, losses: 0, draws: 0, no_contests: 0, ko_wins: 0, verified_fights: 0, declared_fights: 0,
};

/** "12-3-0" (+ " (1 NC)" si hay sin decisión) */
export function formatRecord(r: RecordLine): string {
  const base = `${r.wins}-${r.losses}-${r.draws}`;
  return r.no_contests > 0 ? `${base} (${r.no_contests} NC)` : base;
}

/** "8 verificadas ✅ · 7 declaradas 📝" */
export function formatVerification(r: RecordLine): string {
  const v = `${r.verified_fights} ${r.verified_fights === 1 ? "verificada" : "verificadas"} ✅`;
  if (r.declared_fights === 0) return v;
  return `${v} · ${r.declared_fights} ${r.declared_fights === 1 ? "declarada" : "declaradas"} 📝`;
}

export function totalFights(r: RecordLine): number {
  return r.wins + r.losses + r.draws + r.no_contests;
}

/** % de victorias sobre peleas con decisión (excluye NC). */
export function winRate(r: RecordLine): number {
  const decided = r.wins + r.losses + r.draws;
  return decided === 0 ? 0 : Math.round((r.wins / decided) * 100);
}
