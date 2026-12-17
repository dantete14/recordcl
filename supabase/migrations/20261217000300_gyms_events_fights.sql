-- RecordCL · Fase 0 · Ficha deportiva, gimnasios, organizadores, eventos, peleas y récord

-- ───────────── Ficha deportiva ─────────────
create table public.fighter_profiles (
  person_id uuid primary key references public.people (id) on delete cascade,
  height_cm smallint check (height_cm between 120 and 230),
  reach_cm smallint check (reach_cm between 120 and 240),
  stance public.stance,
  current_weight_kg numeric(5,2) check (current_weight_kg between 30 and 200),
  weight_updated_at timestamptz,
  looking_for_fight boolean not null default false,
  looking_from date,
  looking_to date,
  looking_weight_kg numeric(5,2),
  updated_at timestamptz not null default now()
);
create trigger fighter_profiles_updated before update on public.fighter_profiles
  for each row execute function public.set_updated_at();

create table public.fighter_disciplines (
  person_id uuid not null references public.people (id) on delete cascade,
  discipline public.discipline not null,
  level public.competition_level not null default 'amateur',
  years_experience smallint check (years_experience between 0 and 60),
  grade text,                                   -- cinturón / prajied, configurable
  primary key (person_id, discipline)
);

create table public.weight_entries (
  id bigint generated always as identity primary key,
  person_id uuid not null references public.people (id) on delete cascade,
  weight_kg numeric(5,2) not null check (weight_kg between 30 and 200),
  recorded_at timestamptz not null default now(),
  source text not null default 'perfil'         -- perfil / pesaje
);

-- ───────────── Gimnasios ─────────────
create table public.gyms (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9-]{3,60}$'),
  name text not null check (length(trim(name)) between 2 and 100),
  logo_url text,
  description text,
  founded_year smallint check (founded_year between 1900 and 2100),
  disciplines public.discipline[] not null default '{}',
  region text,
  comuna text,
  phone text,
  whatsapp text,
  email text,
  website text,
  socials jsonb not null default '{}',
  federation text,
  status public.entity_status not null default 'borrador',
  created_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger gyms_updated before update on public.gyms for each row execute function public.set_updated_at();
create index gyms_search_idx on public.gyms using gin (public.search_normalize(name) extensions.gin_trgm_ops);

create table public.gym_locations (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null references public.gyms (id) on delete cascade,
  name text not null default 'Sede principal',
  address text not null,
  region text not null,
  comuna text not null,
  lat double precision,
  lng double precision
);

create table public.gym_admins (
  gym_id uuid not null references public.gyms (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  permission text not null default 'total' check (permission in ('total', 'peleadores')),
  is_owner boolean not null default false,
  primary key (gym_id, user_id)
);

create or replace function public.is_gym_admin(p_gym uuid, p_full boolean default false) returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.gym_admins
     where gym_id = p_gym and user_id = auth.uid() and (not p_full or permission = 'total')
  )
$$;

-- Historial de membresías: cada pelea se atribuye al gimnasio vigente en esa fecha.
create table public.gym_memberships (
  id uuid primary key default gen_random_uuid(),
  gym_id uuid not null references public.gyms (id) on delete cascade,
  person_id uuid not null references public.people (id) on delete cascade,
  discipline public.discipline,                 -- null = todas
  is_primary boolean not null default true,
  status public.membership_status not null,
  initiated_by text not null check (initiated_by in ('peleador', 'gimnasio')),
  started_on date,
  ended_on date,
  created_at timestamptz not null default now(),
  check (ended_on is null or started_on is null or ended_on >= started_on)
);
create index gym_memberships_person_idx on public.gym_memberships (person_id, status);
create index gym_memberships_gym_idx on public.gym_memberships (gym_id, status);

-- Gimnasio de una persona en una fecha (para la atribución de peleas).
create or replace function public.gym_at(p_person uuid, p_on date, p_discipline public.discipline default null)
returns uuid language sql stable set search_path = public
as $$
  select gym_id from public.gym_memberships
   where person_id = p_person
     and status in ('activa', 'finalizada')
     and started_on <= p_on and (ended_on is null or ended_on >= p_on)
     and (discipline is null or p_discipline is null or discipline = p_discipline)
   order by (discipline is not null) desc, is_primary desc, started_on desc
   limit 1
$$;

-- ───────────── Organizadores ─────────────
create table public.organizers (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9-]{3,60}$'),
  name text not null,
  kind text not null default 'persona' check (kind in ('persona', 'empresa')),
  logo_url text,
  description text,
  socials jsonb not null default '{}',
  status public.entity_status not null default 'borrador',
  owner_id uuid not null references public.profiles (id),
  created_at timestamptz not null default now()
);

create table public.organizer_members (
  organizer_id uuid not null references public.organizers (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  primary key (organizer_id, user_id)
);

create or replace function public.is_organizer_member(p_org uuid) returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (select 1 from public.organizers where id = p_org and owner_id = auth.uid())
      or exists (select 1 from public.organizer_members where organizer_id = p_org and user_id = auth.uid())
$$;

-- ───────────── Eventos ─────────────
create table public.events (
  id uuid primary key default gen_random_uuid(),
  organizer_id uuid not null references public.organizers (id) on delete restrict,
  slug text not null unique check (slug ~ '^[a-z0-9-]{3,80}$'),
  name text not null,
  description text,
  poster_url text,
  disciplines public.discipline[] not null,
  kind public.event_kind not null default 'amateur',
  format public.event_format not null default 'cartelera',
  matchmaking_mode public.matchmaking_mode not null default 'estandar',
  visibility public.event_visibility not null default 'borrador',
  tickets_url text,
  registration_deadline timestamptz,
  max_fights smallint,
  cancelled_at timestamptz,
  cancel_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger events_updated before update on public.events for each row execute function public.set_updated_at();

-- Cada fecha es una entidad propia (su sede, cartelera y resultados).
create table public.event_dates (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events (id) on delete cascade,
  starts_at timestamptz not null,
  weigh_in_at timestamptz,
  venue_name text not null,
  address text,
  region text,
  comuna text,
  lat double precision,
  lng double precision
);
create index event_dates_event_idx on public.event_dates (event_id, starts_at);
create index event_dates_starts_idx on public.event_dates (starts_at);

create table public.event_officials (
  event_id uuid not null references public.events (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role text not null check (role in ('juez', 'arbitro', 'mesa', 'medico')),
  primary key (event_id, user_id, role)
);

create or replace function public.can_manage_event(p_event uuid) returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (select 1 from public.events e where e.id = p_event and public.is_organizer_member(e.organizer_id))
$$;

create or replace function public.is_event_official(p_event uuid) returns boolean
language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.event_officials where event_id = p_event and user_id = auth.uid()) $$;

create or replace function public.event_is_public(p_event uuid) returns boolean
language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.events where id = p_event and visibility = 'publicado') $$;

-- ───────────── Peleas (la fuente de verdad del récord) ─────────────
create table public.fights (
  id uuid primary key default gen_random_uuid(),
  origin public.fight_origin not null default 'plataforma',
  verification public.fight_verification not null default 'verificada',
  event_date_id uuid references public.event_dates (id) on delete restrict,
  fought_on date not null,                       -- fecha local (Chile) de la pelea
  discipline public.discipline not null,
  level public.competition_level not null,
  weight_class_id smallint references public.weight_classes (id),
  contracted_weight_kg numeric(5,2),
  is_catchweight boolean not null default false,
  rounds smallint not null default 3 check (rounds between 1 and 15),
  round_minutes numeric(3,1) not null default 3 check (round_minutes between 1 and 5),
  is_title boolean not null default false,
  title_name text,
  is_exhibition boolean not null default false,  -- se muestran pero NO suman
  status public.fight_status not null default 'propuesta',
  bout_order smallint,
  -- Solo peleas declaradas (históricas):
  declared_event_name text,
  evidence_url text,
  created_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint plataforma_tiene_fecha check (origin = 'declarada' or event_date_id is not null),
  constraint declarada_sin_fecha check (origin = 'plataforma' or event_date_id is null),
  constraint plataforma_es_verificada check (origin = 'declarada' or verification = 'verificada')
);
create trigger fights_updated before update on public.fights for each row execute function public.set_updated_at();
create index fights_event_date_idx on public.fights (event_date_id, bout_order);
create index fights_status_idx on public.fights (status);

create table public.fight_participants (
  fight_id uuid not null references public.fights (id) on delete cascade,
  corner public.corner not null,
  person_id uuid references public.people (id) on delete restrict,
  opponent_name text,                          -- rival sin perfil (solo peleas declaradas)
  gym_id uuid references public.gyms (id),     -- gimnasio al momento de la pelea
  weigh_in_kg numeric(5,2),
  made_weight boolean,
  primary key (fight_id, corner),
  constraint tiene_persona_o_nombre check (person_id is not null or opponent_name is not null)
);
create index fight_participants_person_idx on public.fight_participants (person_id);
create index fight_participants_gym_idx on public.fight_participants (gym_id);

-- Congela el gimnasio vigente a la fecha de la pelea.
create or replace function private.fill_participant_gym() returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  v_on date; v_disc public.discipline;
begin
  if new.gym_id is null and new.person_id is not null then
    select fought_on, discipline into v_on, v_disc from public.fights where id = new.fight_id;
    new.gym_id := public.gym_at(new.person_id, v_on, v_disc);
  end if;
  return new;
end $$;
create trigger fight_participants_gym before insert on public.fight_participants
  for each row execute function private.fill_participant_gym();

create table public.fight_results (
  fight_id uuid primary key references public.fights (id) on delete cascade,
  outcome public.fight_outcome not null,
  winner_corner public.corner,                   -- en W.O.: el que SÍ se presentó
  method public.result_method,
  end_round smallint,
  end_time interval,
  scorecards jsonb,
  notes text,
  loaded_by uuid references public.profiles (id),
  loaded_at timestamptz not null default now(),
  review_until timestamptz,                      -- loaded_at + 72 h
  official_at timestamptz,
  client_op_id uuid unique,                      -- idempotencia del Modo Mesa offline
  constraint ganador_si_victoria check (
    (outcome in ('victoria', 'wo')) = (winner_corner is not null)
  ),
  constraint metodo_si_victoria check (outcome = 'victoria' or method is null)
);

create table public.fight_state_history (
  id bigint generated always as identity primary key,
  fight_id uuid not null references public.fights (id) on delete cascade,
  from_status public.fight_status,
  to_status public.fight_status not null,
  changed_by uuid,
  changed_at timestamptz not null default now(),
  reason text
);
create index fight_state_history_idx on public.fight_state_history (fight_id, changed_at);

-- Máquina de estados: transiciones permitidas.
create or replace function public.fight_transition_allowed(p_from public.fight_status, p_to public.fight_status)
returns boolean language sql immutable
as $$
  select case
    when p_to = 'cancelada' then p_from not in ('oficial', 'cancelada', 'rechazada')
    when p_to = 'en_disputa' then p_from = 'en_revision'
    else (p_from, p_to) in (
      ('propuesta', 'invitaciones_enviadas'),
      ('invitaciones_enviadas', 'aceptada'),
      ('invitaciones_enviadas', 'rechazada'),
      ('invitaciones_enviadas', 'propuesta'),      -- cambio de oponente
      ('aceptada', 'propuesta'),                   -- cambio de oponente
      ('confirmada', 'propuesta'),                 -- cambio de oponente
      ('aceptada', 'confirmada'),
      ('confirmada', 'pesaje_realizado'),
      ('confirmada', 'realizada'),
      ('pesaje_realizado', 'realizada'),
      ('realizada', 'resultado_cargado'),
      ('pesaje_realizado', 'resultado_cargado'),
      ('confirmada', 'resultado_cargado'),         -- W.O. sin pesaje
      ('resultado_cargado', 'en_revision'),
      ('en_revision', 'oficial'),
      ('en_disputa', 'en_revision'),
      ('en_disputa', 'oficial')
    )
  end
$$;

create or replace function private.guard_fight_status() returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if tg_op = 'UPDATE' and new.status is distinct from old.status then
    -- Las peleas declaradas no pasan por la cartelera.
    if new.origin = 'plataforma' and not public.fight_transition_allowed(old.status, new.status) then
      raise exception 'No se puede pasar una pelea de "%" a "%".', old.status, new.status using errcode = '22023';
    end if;
    insert into public.fight_state_history (fight_id, from_status, to_status, changed_by, reason)
    values (new.id, old.status, new.status, auth.uid(), current_setting('recordcl.reason', true));
  elsif tg_op = 'INSERT' then
    insert into public.fight_state_history (fight_id, from_status, to_status, changed_by)
    values (new.id, null, new.status, auth.uid());
  end if;
  return new;
end $$;
create trigger fights_status_guard after insert or update of status on public.fights
  for each row execute function private.guard_fight_status();

-- ───────────── Récord: SIEMPRE calculado, nunca escrito a mano ─────────────
-- Una fila por (persona, pelea) con su resultado desde el punto de vista de esa persona.
-- Cuentan: peleas en estado 'oficial', que no sean exhibición ni W.O.
create or replace view public.fighter_fight_lines
with (security_invoker = true) as
select
  fp.person_id,
  f.id as fight_id,
  f.fought_on,
  f.discipline,
  f.level,
  f.origin,
  f.verification,
  f.is_exhibition,
  f.is_title,
  f.title_name,
  f.event_date_id,
  fp.corner,
  fp.gym_id,
  opp.person_id as opponent_id,
  coalesce(op.full_name, opp.opponent_name) as opponent_name,
  r.outcome,
  r.method,
  r.end_round,
  case
    when r.outcome = 'victoria' and r.winner_corner = fp.corner then 'V'
    when r.outcome = 'victoria' then 'D'
    when r.outcome = 'empate' then 'E'
    when r.outcome = 'sin_decision' then 'NC'
    when r.outcome = 'wo' and r.winner_corner = fp.corner then 'WO_RIVAL'   -- el rival no se presentó
    when r.outcome = 'wo' then 'WO_PROPIO'                                  -- no se presentó
  end as result
from public.fight_participants fp
join public.fights f on f.id = fp.fight_id
join public.fight_results r on r.fight_id = f.id
join public.fight_participants opp on opp.fight_id = f.id and opp.corner <> fp.corner
left join public.people op on op.id = opp.person_id
where f.status = 'oficial' and fp.person_id is not null;

-- Récord por persona, disciplina, nivel y rango de fechas.
create or replace function public.fighter_record(
  p_person uuid,
  p_discipline public.discipline,
  p_level public.competition_level,
  p_from date default null,
  p_to date default null
) returns table (
  wins int, losses int, draws int, no_contests int, ko_wins int, ko_losses int,
  verified_fights int, declared_fights int, exhibitions int, no_shows int
)
language sql stable set search_path = public
as $$
  with l as (
    select * from public.fighter_fight_lines
     where person_id = p_person and discipline = p_discipline and level = p_level
       and (p_from is null or fought_on >= p_from)
       and (p_to is null or fought_on <= p_to)
  ), counted as (
    select * from l where not is_exhibition and result in ('V', 'D', 'E', 'NC')
  )
  select
    count(*) filter (where result = 'V')::int,
    count(*) filter (where result = 'D')::int,
    count(*) filter (where result = 'E')::int,
    count(*) filter (where result = 'NC')::int,
    count(*) filter (where result = 'V' and method in ('ko', 'tko'))::int,
    count(*) filter (where result = 'D' and method in ('ko', 'tko'))::int,
    count(*) filter (where verification = 'verificada')::int,
    count(*) filter (where verification = 'declarada')::int,
    (select count(*) from l where is_exhibition and result in ('V', 'D', 'E', 'NC'))::int,
    (select count(*) from l where result = 'WO_PROPIO')::int
  from counted
$$;

-- Resumen por persona/disciplina/nivel (todo el historial), para listados y búsqueda.
create or replace view public.fighter_records
with (security_invoker = true) as
select
  person_id, discipline, level,
  count(*) filter (where result = 'V' and not is_exhibition)::int as wins,
  count(*) filter (where result = 'D' and not is_exhibition)::int as losses,
  count(*) filter (where result = 'E' and not is_exhibition)::int as draws,
  count(*) filter (where result = 'NC' and not is_exhibition)::int as no_contests,
  count(*) filter (where result = 'V' and not is_exhibition and method in ('ko', 'tko'))::int as ko_wins,
  count(*) filter (where result in ('V', 'D', 'E', 'NC') and not is_exhibition and verification = 'verificada')::int as verified_fights,
  count(*) filter (where result in ('V', 'D', 'E', 'NC') and not is_exhibition and verification = 'declarada')::int as declared_fights,
  count(*) filter (where result = 'WO_PROPIO')::int as no_shows,
  max(fought_on) filter (where result in ('V', 'D', 'E', 'NC')) as last_fight_on
from public.fighter_fight_lines
group by person_id, discipline, level;

-- Estadísticas de gimnasio (atribución por fecha) con rango de fechas.
create or replace function public.gym_stats(
  p_gym uuid, p_discipline public.discipline default null, p_from date default null, p_to date default null
) returns table (fights int, wins int, losses int, draws int, ko_wins int, titles int)
language sql stable set search_path = public
as $$
  select
    count(*) filter (where result in ('V', 'D', 'E', 'NC'))::int,
    count(*) filter (where result = 'V')::int,
    count(*) filter (where result = 'D')::int,
    count(*) filter (where result = 'E')::int,
    count(*) filter (where result = 'V' and method in ('ko', 'tko'))::int,
    count(*) filter (where result = 'V' and is_title)::int
  from public.fighter_fight_lines
  where gym_id = p_gym and not is_exhibition
    and (p_discipline is null or discipline = p_discipline)
    and (p_from is null or fought_on >= p_from)
    and (p_to is null or fought_on <= p_to)
$$;

-- ───────────── RLS ─────────────
alter table public.fighter_profiles enable row level security;
alter table public.fighter_disciplines enable row level security;
alter table public.weight_entries enable row level security;
alter table public.gyms enable row level security;
alter table public.gym_locations enable row level security;
alter table public.gym_admins enable row level security;
alter table public.gym_memberships enable row level security;
alter table public.organizers enable row level security;
alter table public.organizer_members enable row level security;
alter table public.events enable row level security;
alter table public.event_dates enable row level security;
alter table public.event_officials enable row level security;
alter table public.fights enable row level security;
alter table public.fight_participants enable row level security;
alter table public.fight_results enable row level security;
alter table public.fight_state_history enable row level security;

-- Ficha deportiva: pública; la edita el dueño.
create policy fp_read on public.fighter_profiles for select using (true);
create policy fp_own on public.fighter_profiles for all
  using (person_id = public.my_person_id()) with check (person_id = public.my_person_id());
create policy fd_read on public.fighter_disciplines for select using (true);
create policy fd_own on public.fighter_disciplines for all
  using (person_id = public.my_person_id()) with check (person_id = public.my_person_id());
create policy we_read on public.weight_entries for select using (true);
create policy we_own_insert on public.weight_entries for insert
  with check (person_id = public.my_person_id() and source = 'perfil');

-- Gimnasios: públicos salvo borradores (visibles para sus admins y moderadores).
create policy gyms_read on public.gyms for select
  using (status in ('verificado', 'cerrado', 'en_revision') or public.is_gym_admin(id) or public.is_moderator());
create policy gyms_update on public.gyms for update
  using (public.is_gym_admin(id, true)) with check (public.is_gym_admin(id, true));
revoke insert, update, delete on public.gyms from anon, authenticated;  -- alta vía RPC (Fase 1)
grant update (name, logo_url, description, founded_year, disciplines, region, comuna, phone, whatsapp,
  email, website, socials, federation) on public.gyms to authenticated;
create policy gl_read on public.gym_locations for select using (true);
create policy gl_write on public.gym_locations for all
  using (public.is_gym_admin(gym_id, true)) with check (public.is_gym_admin(gym_id, true));
create policy ga_read on public.gym_admins for select using (true);
revoke insert, update, delete on public.gym_admins from anon, authenticated;  -- vía RPC (Fase 1)
-- Membresías: las activas/finalizadas son públicas (historial); las pendientes solo las partes.
create policy gm_read on public.gym_memberships for select
  using (status in ('activa', 'finalizada') or person_id = public.my_person_id()
         or public.is_gym_admin(gym_id) or public.is_moderator());
revoke insert, update, delete on public.gym_memberships from anon, authenticated;  -- vía RPC (Fase 2)

-- Organizadores
create policy org_read on public.organizers for select
  using (status in ('verificado', 'en_revision') or public.is_organizer_member(id) or public.is_moderator());
create policy org_update on public.organizers for update
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
revoke insert, update, delete on public.organizers from anon, authenticated;  -- alta vía RPC (Fase 1)
grant update (name, kind, logo_url, description, socials) on public.organizers to authenticated;
create policy orgm_read on public.organizer_members for select using (public.is_organizer_member(organizer_id));
revoke insert, update, delete on public.organizer_members from anon, authenticated;

-- Eventos: publicados para todos; borradores/privados para su organizador, oficiales y moderadores.
create policy events_read on public.events for select
  using (visibility = 'publicado' or public.is_organizer_member(organizer_id)
         or public.is_event_official(id) or public.is_moderator());
create policy events_insert on public.events for insert
  with check (public.is_organizer_member(organizer_id) and visibility = 'borrador');
create policy events_update on public.events for update
  using (public.is_organizer_member(organizer_id)) with check (public.is_organizer_member(organizer_id));
-- Publicar o cancelar pasa por funciones (revisión del moderador, aviso masivo).
revoke update, delete on public.events from anon, authenticated;
grant update (name, description, poster_url, disciplines, kind, format, matchmaking_mode, tickets_url,
  registration_deadline, max_fights) on public.events to authenticated;
revoke insert on public.events from anon;
create policy ed_read on public.event_dates for select
  using (public.event_is_public(event_id) or public.can_manage_event(event_id)
         or public.is_event_official(event_id) or public.is_moderator());
create policy ed_write on public.event_dates for all
  using (public.can_manage_event(event_id)) with check (public.can_manage_event(event_id));
create policy eo_read on public.event_officials for select
  using (public.event_is_public(event_id) or public.can_manage_event(event_id) or user_id = auth.uid());
create policy eo_write on public.event_officials for all
  using (public.can_manage_event(event_id)) with check (public.can_manage_event(event_id));

-- Peleas: se leen si su evento es público (o son declaradas), o si eres parte.
create or replace function public.can_read_fight(p_fight uuid) returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.fights f
    left join public.event_dates ed on ed.id = f.event_date_id
    where f.id = p_fight and (
      (f.origin = 'declarada' and f.status = 'oficial')
      or (ed.event_id is not null and (public.event_is_public(ed.event_id) or public.can_manage_event(ed.event_id)
                                       or public.is_event_official(ed.event_id)))
      or exists (select 1 from public.fight_participants p where p.fight_id = f.id and p.person_id = public.my_person_id())
      or public.is_moderator()
    )
  )
$$;
create policy fights_read on public.fights for select using (public.can_read_fight(id));
create policy fp_parts_read on public.fight_participants for select using (public.can_read_fight(fight_id));
create policy fr_read on public.fight_results for select using (public.can_read_fight(fight_id));
create policy fsh_read on public.fight_state_history for select using (public.can_read_fight(fight_id));

-- Escritura de peleas/resultados: SOLO por funciones (Fase 3: cartelera, Modo Mesa, declaradas).
revoke insert, update, delete on public.fights, public.fight_participants, public.fight_results,
  public.fight_state_history from anon, authenticated;

revoke execute on function private.fill_participant_gym() from public;
revoke execute on function private.guard_fight_status() from public;
