import "server-only";
import { cacheLife, cacheTag } from "next/cache";
import { publicClient } from "@/lib/supabase/public";
import type { Discipline, Level, RecordLine } from "@recordcl/domain";

export type UpcomingEvent = {
  id: string; slug: string; name: string; disciplines: Discipline[]; kind: string;
  date: { starts_at: string; venue_name: string; comuna: string | null } | null;
  fights: number;
};

/** Próximos eventos públicos (por fecha de inicio). */
export async function getUpcomingEvents(limit = 4): Promise<UpcomingEvent[]> {
  "use cache";
  cacheLife("minutes");
  cacheTag("events");
  const db = publicClient();
  const { data, error } = await db
    .from("event_dates")
    .select("starts_at, venue_name, comuna, events!inner(id, slug, name, disciplines, kind), fights(count)")
    .gte("starts_at", new Date().toISOString())
    .order("starts_at")
    .limit(limit);
  if (error) throw error;
  return (data ?? []).map((d) => {
    const e = d.events as unknown as Omit<UpcomingEvent, "date" | "fights">;
    return { ...e, date: { starts_at: d.starts_at, venue_name: d.venue_name, comuna: d.comuna }, fights: (d.fights as unknown as { count: number }[])[0]?.count ?? 0 };
  });
}

export type RecentResult = {
  id: string; fought_on: string; discipline: Discipline; level: Level; is_title: boolean; title_name: string | null;
  event: { name: string; slug: string } | null;
  red: { id: string; name: string } | null; blue: { id: string; name: string } | null;
  outcome: string; winner: "rojo" | "azul" | null; method: string | null; end_round: number | null;
};

/** Últimos resultados oficiales de eventos de la plataforma. */
export async function getRecentResults(limit = 6): Promise<RecentResult[]> {
  "use cache";
  cacheLife("minutes");
  cacheTag("results");
  const db = publicClient();
  const { data, error } = await db
    .from("fights")
    .select(`id, fought_on, discipline, level, is_title, title_name, bout_order,
      event_dates(events(name, slug)),
      fight_participants(corner, person_id, people(full_name, nickname)),
      fight_results!inner(outcome, winner_corner, method, end_round)`)
    .eq("status", "oficial").eq("origin", "plataforma").eq("is_exhibition", false)
    .order("fought_on", { ascending: false }).order("bout_order")
    .limit(limit);
  if (error) throw error;
  type P = { corner: "rojo" | "azul"; person_id: string; people: { full_name: string; nickname: string | null } | null };
  return (data ?? []).map((f) => {
    const parts = f.fight_participants as unknown as P[];
    const side = (c: "rojo" | "azul") => {
      const p = parts.find((x) => x.corner === c);
      return p?.people ? { id: p.person_id, name: p.people.full_name } : null;
    };
    const r = f.fight_results as unknown as { outcome: string; winner_corner: "rojo" | "azul" | null; method: string | null; end_round: number | null };
    const ev = (f.event_dates as unknown as { events: { name: string; slug: string } } | null)?.events ?? null;
    return {
      id: f.id, fought_on: f.fought_on, discipline: f.discipline, level: f.level, is_title: f.is_title, title_name: f.title_name,
      event: ev, red: side("rojo"), blue: side("azul"),
      outcome: r.outcome, winner: r.winner_corner, method: r.method, end_round: r.end_round,
    };
  });
}

export type FeaturedFighter = RecordLine & {
  person_id: string; discipline: Discipline; level: Level;
  full_name: string; nickname: string | null; verification_level: string; region: string | null;
};

/** Peleadores con más victorias (récord calculado). */
export async function getFeaturedFighters(limit = 6): Promise<FeaturedFighter[]> {
  "use cache";
  cacheLife("minutes");
  cacheTag("records");
  const db = publicClient();
  const { data: recs, error } = await db
    .from("fighter_records")
    .select("person_id, discipline, level, wins, losses, draws, no_contests, ko_wins, verified_fights, declared_fights")
    .order("wins", { ascending: false }).order("losses").limit(limit);
  if (error) throw error;
  const ids = [...new Set((recs ?? []).map((r) => r.person_id))];
  const { data: people } = await db.from("people").select("id, full_name, nickname, verification_level, region").in("id", ids);
  const byId = new Map((people ?? []).map((p) => [p.id, p]));
  return (recs ?? []).flatMap((r) => {
    const p = byId.get(r.person_id);
    return p ? [{ ...r, full_name: p.full_name, nickname: p.nickname, verification_level: p.verification_level, region: p.region }] : [];
  });
}
