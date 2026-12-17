import { Suspense } from "react";
import { DISCIPLINES, formatDateTime } from "@recordcl/domain";
import { Card, SectionTitle } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { ButtonLink } from "@/components/ui/button";
import { FighterCard } from "@/components/fight/fighter-card";
import { ResultRow } from "@/components/fight/result-row";
import { getFeaturedFighters, getRecentResults, getUpcomingEvents } from "@/lib/queries";

function Skeleton({ rows = 3 }: { rows?: number }) {
  return (
    <div className="grid gap-3">
      {Array.from({ length: rows }, (_, i) => <div key={i} className="h-24 animate-pulse rounded-2xl bg-surface" />)}
    </div>
  );
}

async function UpcomingEvents() {
  const events = await getUpcomingEvents();
  if (events.length === 0) return <p className="text-sm text-muted">No hay eventos próximos publicados.</p>;
  return (
    <ul className="grid gap-3 sm:grid-cols-2">
      {events.map((e) => (
        <li key={e.id}>
          <Card className="h-full">
            <p className="text-xs font-semibold uppercase tracking-wide text-red">{e.date && formatDateTime(e.date.starts_at)}</p>
            <h3 className="mt-1 font-display text-2xl leading-tight">{e.name}</h3>
            <p className="text-sm text-muted">{e.date?.venue_name}{e.date?.comuna ? ` · ${e.date.comuna}` : ""}</p>
            <div className="mt-3 flex flex-wrap gap-1.5">
              {e.disciplines.map((d) => <Badge key={d}>{DISCIPLINES[d].icon} {DISCIPLINES[d].label}</Badge>)}
              <Badge tone="gold">{e.fights} peleas</Badge>
            </div>
          </Card>
        </li>
      ))}
    </ul>
  );
}

async function RecentResults() {
  const results = await getRecentResults();
  return <ul className="grid gap-3 md:grid-cols-2">{results.map((r) => <ResultRow key={r.id} r={r} />)}</ul>;
}

async function FeaturedFighters() {
  const fighters = await getFeaturedFighters();
  return (
    <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
      {fighters.map((f) => <FighterCard key={`${f.person_id}-${f.discipline}-${f.level}`} f={f} />)}
    </div>
  );
}

export default function HomePage() {
  return (
    <div className="grid gap-8">
      <section className="relative overflow-hidden rounded-3xl border border-line bg-gradient-to-br from-red/25 via-surface to-blue/25 p-6 md:p-10">
        <h1 className="font-display text-4xl leading-none md:text-6xl">Récords reales.<br /><span className="text-gold">Peleas parejas.</span></h1>
        <p className="mt-3 max-w-xl text-muted">
          RecordCL muestra el récord verificado de cada peleador de Boxeo, Kickboxing, MMA y Muay Thai en Chile.
          Se calcula solo, a partir de las peleas registradas: nadie lo puede inflar a mano.
        </p>
        <div className="mt-5 flex flex-wrap gap-2">
          <ButtonLink href="/buscar">Buscar peleador</ButtonLink>
          <ButtonLink href="/ingresar?modo=registro" variant="secondary">Crear cuenta</ButtonLink>
        </div>
      </section>

      <section className="grid gap-3">
        <SectionTitle>Próximos eventos</SectionTitle>
        <Suspense fallback={<Skeleton rows={2} />}><UpcomingEvents /></Suspense>
      </section>

      <section className="grid gap-3">
        <SectionTitle>Resultados recientes</SectionTitle>
        <Suspense fallback={<Skeleton />}><RecentResults /></Suspense>
      </section>

      <section className="grid gap-3">
        <SectionTitle>Peleadores destacados</SectionTitle>
        <p className="-mt-2 text-sm text-muted">✅ verificadas = peleas en eventos de la app o confirmadas · 📝 declaradas = historial agregado por el propio peleador.</p>
        <Suspense fallback={<Skeleton />}><FeaturedFighters /></Suspense>
      </section>
    </div>
  );
}
