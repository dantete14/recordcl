-- RecordCL · Fase 0 · Cuentas, personas, datos privados y roles
--
-- Principio: una cuenta (auth.users / profiles) = una persona natural.
-- "people" es la persona deportiva y puede existir SIN cuenta (perfil provisional
-- creado por un organizador). Al reclamarlo, se le asigna user_id y hereda su historial.

-- ───────────── Cuenta ─────────────
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '',
  avatar_url text,
  onboarding_step smallint not null default 0,  -- para "te faltan N pasos"
  onboarding_done boolean not null default false,
  intents text[] not null default '{}',          -- pelear / gimnasio / organizar / mirar
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger profiles_updated before update on public.profiles
  for each row execute function public.set_updated_at();

-- ───────────── Roles (acumulables) ─────────────
create table public.user_roles (
  user_id uuid not null references public.profiles (id) on delete cascade,
  role public.app_role not null,
  granted_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  primary key (user_id, role)
);

create or replace function public.has_role(p_role public.app_role, p_user uuid default auth.uid())
returns boolean language sql stable security definer
set search_path = public
as $$ select exists (select 1 from public.user_roles where user_id = p_user and role = p_role) $$;

create or replace function public.is_moderator() returns boolean
language sql stable security definer set search_path = public
as $$ select public.has_role('moderador') $$;

-- El usuario activa por sí mismo solo roles "de uso"; moderador y oficial se asignan.
create or replace function public.activate_role(p_role public.app_role) returns void
language plpgsql security definer set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Debes iniciar sesión.' using errcode = '28000';
  end if;
  if p_role not in ('peleador', 'entrenador', 'admin_gimnasio', 'organizador') then
    raise exception 'Este rol no se puede activar desde el perfil.' using errcode = '42501';
  end if;
  insert into public.user_roles (user_id, role, granted_by) values (auth.uid(), p_role, auth.uid())
  on conflict do nothing;
  -- Activar "peleador" crea la ficha deportiva si aún no existe.
  if p_role = 'peleador' then
    perform public.ensure_my_person();
  end if;
end $$;

create or replace function public.deactivate_role(p_role public.app_role) returns void
language plpgsql security definer set search_path = public
as $$
begin
  if p_role not in ('peleador', 'entrenador', 'admin_gimnasio', 'organizador') then
    raise exception 'Este rol no se puede quitar desde el perfil.' using errcode = '42501';
  end if;
  delete from public.user_roles where user_id = auth.uid() and role = p_role;
end $$;

-- Solo moderadores asignan moderador u oficial de plataforma.
create or replace function public.grant_role(p_user uuid, p_role public.app_role) returns void
language plpgsql security definer set search_path = public
as $$
begin
  if not public.is_moderator() then
    raise exception 'No tienes permiso para asignar roles.' using errcode = '42501';
  end if;
  insert into public.user_roles (user_id, role, granted_by) values (p_user, p_role, auth.uid())
  on conflict do nothing;
  perform public.log_audit('role.grant', 'user_roles', p_user::text, null, jsonb_build_object('role', p_role));
end $$;

-- ───────────── Persona deportiva (pública) ─────────────
create table public.people (
  id uuid primary key default gen_random_uuid(),
  user_id uuid unique references public.profiles (id) on delete set null,
  full_name text not null check (length(trim(full_name)) between 3 and 120),
  nickname text check (nickname is null or length(nickname) <= 40),
  sex public.sex,
  nationality text not null default 'CL',       -- ISO-3166 alfa-2
  region text,
  comuna text,
  avatar_url text,
  bio text check (bio is null or length(bio) <= 600),
  socials jsonb not null default '{}',          -- { instagram, tiktok, youtube }
  is_provisional boolean not null default false, -- creado por un organizador, sin cuenta
  created_by uuid references public.profiles (id),
  status public.person_status not null default 'activo',
  verification_level public.verification_level not null default 'sin_verificar',
  is_minor boolean not null default false,       -- mantenido por trigger desde private.person_identity
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger people_updated before update on public.people
  for each row execute function public.set_updated_at();
create index people_search_idx on public.people
  using gin ((public.search_normalize(full_name) || ' ' || public.search_normalize(nickname)) extensions.gin_trgm_ops);
create index people_region_idx on public.people (region);

-- Datos sensibles: esquema privado, sin acceso desde la API.
create table private.person_identity (
  person_id uuid primary key references public.people (id) on delete cascade,
  document_type public.document_type not null,
  document_number text not null,                -- RUT normalizado "12345678-9" o n° de pasaporte
  document_country text not null default 'CL',
  birth_date date,
  emergency_contact_name text,
  emergency_contact_phone text,
  updated_at timestamptz not null default now(),
  constraint rut_valido check (document_type <> 'rut' or public.is_valid_rut(document_number)),
  -- Una persona = un documento. Si alguien repite un RUT ⇒ flujo "Reclamar identidad".
  constraint documento_unico unique (document_type, document_country, document_number)
);

-- Edad (lo único público derivado de la fecha de nacimiento).
create or replace function public.person_age(p_person uuid) returns int
language sql stable security definer set search_path = public, private
as $$
  select extract(year from age((now() at time zone 'America/Santiago')::date, birth_date))::int
  from private.person_identity where person_id = p_person
$$;

create or replace function private.sync_is_minor() returns trigger
language plpgsql security definer set search_path = public, private
as $$
begin
  update public.people
     set is_minor = coalesce(public.person_age(new.person_id) < 18, false)
   where id = new.person_id;
  return new;
end $$;
create trigger person_identity_minor after insert or update of birth_date on private.person_identity
  for each row execute function private.sync_is_minor();

-- La persona de la cuenta actual (la crea si no existe).
create or replace function public.ensure_my_person() returns uuid
language plpgsql security definer set search_path = public
as $$
declare
  v_id uuid;
  v_name text;
begin
  if auth.uid() is null then
    raise exception 'Debes iniciar sesión.' using errcode = '28000';
  end if;
  select id into v_id from public.people where user_id = auth.uid();
  if v_id is null then
    select coalesce(nullif(display_name, ''), 'Sin nombre') into v_name from public.profiles where id = auth.uid();
    insert into public.people (user_id, full_name, created_by)
    values (auth.uid(), rpad(v_name, 3, '.'), auth.uid())
    returning id into v_id;
  end if;
  return v_id;
end $$;

create or replace function public.my_person_id() returns uuid
language sql stable security definer set search_path = public
as $$ select id from public.people where user_id = auth.uid() $$;

-- Cargar los datos privados propios (RUT, fecha de nacimiento, emergencia).
-- Nunca devuelve el documento: solo confirma.
create or replace function public.set_my_identity(
  p_document_type public.document_type,
  p_document_number text,
  p_document_country text default 'CL',
  p_birth_date date default null,
  p_emergency_name text default null,
  p_emergency_phone text default null
) returns void
language plpgsql security definer set search_path = public, private
as $$
declare
  v_person uuid := public.ensure_my_person();
  v_level public.verification_level;
begin
  select verification_level into v_level from public.people where id = v_person;
  if v_level = 'identidad' and exists (
    select 1 from private.person_identity
     where person_id = v_person
       and (document_number <> upper(trim(p_document_number)) or document_type <> p_document_type)
  ) then
    raise exception 'Tu identidad ya está verificada. Para cambiar tu documento, contacta a soporte.' using errcode = '42501';
  end if;
  if exists (
    select 1 from private.person_identity
     where document_type = p_document_type and document_country = upper(p_document_country)
       and document_number = upper(trim(p_document_number)) and person_id <> v_person
  ) then
    raise exception 'Este documento ya está registrado. Si es tuyo, puedes reclamar tu identidad.'
      using errcode = '23505', hint = 'reclamar_identidad';
  end if;
  insert into private.person_identity as pi
    (person_id, document_type, document_number, document_country, birth_date, emergency_contact_name, emergency_contact_phone)
  values (v_person, p_document_type, upper(trim(p_document_number)), upper(p_document_country), p_birth_date, p_emergency_name, p_emergency_phone)
  on conflict (person_id) do update set
    document_type = excluded.document_type,
    document_number = excluded.document_number,
    document_country = excluded.document_country,
    birth_date = coalesce(excluded.birth_date, pi.birth_date),
    emergency_contact_name = coalesce(excluded.emergency_contact_name, pi.emergency_contact_name),
    emergency_contact_phone = coalesce(excluded.emergency_contact_phone, pi.emergency_contact_phone),
    updated_at = now();
end $$;

-- ───────────── Verificación de identidad ─────────────
create table public.identity_verifications (
  id uuid primary key default gen_random_uuid(),
  person_id uuid not null references public.people (id) on delete cascade,
  status public.verification_status not null default 'pendiente',
  -- Rutas en el bucket privado; nunca públicas.
  doc_front_path text,
  doc_back_path text,
  selfie_path text,
  submitted_at timestamptz not null default now(),
  reviewed_by uuid references public.profiles (id),
  reviewed_at timestamptz,
  rejection_reason text
);
create index identity_verifications_queue_idx on public.identity_verifications (status, submitted_at);

-- ───────────── Nueva cuenta ⇒ perfil ─────────────
create or replace function private.handle_new_user() returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, display_name, avatar_url)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name', ''),
    new.raw_user_meta_data ->> 'avatar_url'
  )
  on conflict (id) do nothing;
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function private.handle_new_user();

-- ───────────── RLS ─────────────
alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.people enable row level security;
alter table public.identity_verifications enable row level security;
alter table public.weight_classes enable row level security;
alter table public.audit_log enable row level security;
alter table private.person_identity enable row level security;  -- sin políticas: nadie vía API

-- profiles: cada uno ve y edita el suyo; moderadores ven todos.
create policy profiles_select_own on public.profiles for select
  using (id = auth.uid() or public.is_moderator());
create policy profiles_update_own on public.profiles for update
  using (id = auth.uid()) with check (id = auth.uid());

-- user_roles: públicos (mostrar "Organizador", "Entrenador"); se escriben solo por RPC.
create policy user_roles_select_all on public.user_roles for select using (true);

-- people: perfil público para todos, salvo suspendidos (solo moderadores y el propio).
create policy people_select_public on public.people for select
  using (status <> 'suspendido' or user_id = auth.uid() or public.is_moderator());
create policy people_update_own on public.people for update
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Columnas que el dueño puede editar (verificación, estado y vínculo NO).
revoke insert, update, delete on public.people from anon, authenticated;
grant update (full_name, nickname, sex, nationality, region, comuna, avatar_url, bio, socials)
  on public.people to authenticated;
revoke insert, update, delete on public.user_roles from anon, authenticated;
revoke insert, delete on public.profiles from anon, authenticated;
revoke update on public.profiles from anon, authenticated;
grant update (display_name, avatar_url, onboarding_step, onboarding_done, intents) on public.profiles to authenticated;

-- identity_verifications: la persona ve las suyas; moderadores todas.
create policy idv_select on public.identity_verifications for select
  using (person_id = public.my_person_id() or public.is_moderator());
create policy idv_insert_own on public.identity_verifications for insert
  with check (person_id = public.my_person_id() and status = 'pendiente');
revoke update, delete on public.identity_verifications from anon, authenticated;

-- Catálogos: lectura pública; escritura solo moderadores.
create policy weight_classes_read on public.weight_classes for select using (true);
create policy weight_classes_mod on public.weight_classes for all
  using (public.is_moderator()) with check (public.is_moderator());

-- Auditoría: solo moderadores leen; nadie escribe directo.
create policy audit_mod_read on public.audit_log for select using (public.is_moderator());
revoke insert, update, delete on public.audit_log from anon, authenticated;

-- Funciones internas no invocables desde la API.
revoke execute on function private.handle_new_user() from public;
revoke execute on function private.sync_is_minor() from public;
