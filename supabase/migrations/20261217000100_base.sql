-- RecordCL · Fase 0 · Base: extensiones, tipos, catálogos, auditoría
-- Zona horaria de negocio: America/Santiago (las columnas timestamptz guardan UTC).

create schema if not exists extensions;
create extension if not exists pg_trgm with schema extensions;
create extension if not exists unaccent with schema extensions;
create extension if not exists pgcrypto with schema extensions;

-- Esquema privado: NO se expone por la API (PostgREST solo expone "public").
-- Aquí viven RUT, fechas de nacimiento y otros datos sensibles.
create schema if not exists private;
revoke all on schema private from public;
do $$ begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    execute 'revoke all on schema private from anon, authenticated';
  end if;
end $$;

-- ───────────── Tipos ─────────────
create type public.discipline as enum ('boxeo', 'kickboxing', 'mma', 'muay_thai');
create type public.competition_level as enum ('amateur', 'profesional');
create type public.sex as enum ('masculino', 'femenino');
create type public.app_role as enum ('peleador', 'entrenador', 'admin_gimnasio', 'organizador', 'oficial', 'moderador');
create type public.stance as enum ('diestro', 'zurdo', 'cambia');
create type public.verification_level as enum ('sin_verificar', 'identidad');
create type public.verification_status as enum ('pendiente', 'en_revision', 'verificado', 'rechazado');
create type public.document_type as enum ('rut', 'pasaporte', 'otro');
create type public.person_status as enum ('activo', 'retirado', 'suspendido');
create type public.entity_status as enum ('borrador', 'en_revision', 'verificado', 'rechazado', 'cerrado');
create type public.membership_status as enum ('solicitada', 'invitada', 'activa', 'rechazada', 'finalizada');
create type public.event_kind as enum ('amateur', 'profesional', 'mixto', 'exhibicion');
create type public.event_format as enum ('cartelera', 'torneo', 'liga', 'titulo');
create type public.matchmaking_mode as enum ('estricto', 'estandar', 'libre');
create type public.event_visibility as enum ('borrador', 'publicado', 'privado');
create type public.fight_origin as enum ('plataforma', 'declarada');
create type public.fight_verification as enum ('verificada', 'declarada');
create type public.corner as enum ('rojo', 'azul');
create type public.fight_status as enum (
  'propuesta', 'invitaciones_enviadas', 'aceptada', 'confirmada', 'pesaje_realizado',
  'realizada', 'resultado_cargado', 'en_revision', 'oficial',
  'rechazada', 'cancelada', 'en_disputa'
);
create type public.fight_outcome as enum ('victoria', 'empate', 'sin_decision', 'wo');
create type public.result_method as enum (
  'ko', 'tko', 'decision_unanime', 'decision_dividida', 'decision_mayoritaria',
  'sumision', 'descalificacion', 'abandono', 'detencion_medica'
);

-- ───────────── Utilidades ─────────────
create or replace function public.set_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- unaccent() no es IMMUTABLE; envoltorio para usar en índices de búsqueda.
create or replace function public.search_normalize(t text) returns text
language sql immutable parallel safe
set search_path = public, extensions, pg_catalog
as $$ select lower(extensions.unaccent('extensions.unaccent'::regdictionary, coalesce(t, ''))) $$;

-- Validación de RUT en la base (misma regla que packages/domain/src/rut.ts).
-- Recibe el formato normalizado "12345678-9".
create or replace function public.is_valid_rut(rut text) returns boolean
language plpgsql immutable parallel safe
set search_path = pg_catalog
as $$
declare
  body text; dv text; s int := 0; f int := 2; r int; expected text;
begin
  if rut is null or rut !~ '^[1-9][0-9]{6,7}-[0-9K]$' then return false; end if;
  body := split_part(rut, '-', 1);
  dv := split_part(rut, '-', 2);
  for i in reverse length(body)..1 loop
    s := s + substr(body, i, 1)::int * f;
    f := case when f = 7 then 2 else f + 1 end;
  end loop;
  r := 11 - (s % 11);
  expected := case r when 11 then '0' when 10 then 'K' else r::text end;
  return expected = dv;
end $$;

-- ───────────── Catálogos configurables ─────────────
create table public.weight_classes (
  id smallint generated always as identity primary key,
  discipline public.discipline not null,
  level public.competition_level,           -- null = aplica a ambos niveles
  sex public.sex,                            -- null = aplica a ambos
  name text not null,
  min_kg numeric(5,2) not null,
  max_kg numeric(5,2),                       -- null = sin límite superior
  sort smallint not null,
  unique (discipline, level, sex, name)
);
comment on table public.weight_classes is 'Categorías de peso por disciplina. Editables por moderadores.';

-- Categoría que corresponde a un peso.
create or replace function public.weight_class_for(
  p_discipline public.discipline, p_level public.competition_level, p_sex public.sex, p_kg numeric
) returns public.weight_classes
language sql stable
set search_path = public
as $$
  select wc.* from public.weight_classes wc
  where wc.discipline = p_discipline
    and (wc.level is null or wc.level = p_level)
    and (wc.sex is null or wc.sex = p_sex)
    and p_kg > wc.min_kg and (wc.max_kg is null or p_kg <= wc.max_kg)
  order by (wc.level is not null) desc, (wc.sex is not null) desc, wc.sort
  limit 1
$$;

-- ───────────── Auditoría ─────────────
create table public.audit_log (
  id bigint generated always as identity primary key,
  at timestamptz not null default now(),
  actor_id uuid,                     -- auth.users.id (null = sistema)
  action text not null,              -- ej. 'fight.status', 'identity.approve', 'document.open'
  entity text not null,              -- tabla / tipo
  entity_id text,
  reason text,
  data jsonb not null default '{}'
);
create index audit_log_entity_idx on public.audit_log (entity, entity_id, at desc);

create or replace function public.log_audit(p_action text, p_entity text, p_entity_id text, p_reason text default null, p_data jsonb default '{}')
returns void language sql security definer
set search_path = public
as $$
  insert into public.audit_log (actor_id, action, entity, entity_id, reason, data)
  values (auth.uid(), p_action, p_entity, p_entity_id, p_reason, coalesce(p_data, '{}'));
$$;
revoke execute on function public.log_audit(text, text, text, text, jsonb) from public, anon, authenticated;
