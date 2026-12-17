// Genera supabase/seed.sql con datos 100 % ficticios y reproducibles.
// Uso: pnpm db:seed:gen
//
// Nada aquí corresponde a personas reales: nombres combinados al azar, RUTs con
// dígito verificador válido pero generados, gimnasios y eventos inventados.

let seed = 20261217;
const rnd = () => ((seed = (seed * 1664525 + 1013904223) % 4294967296) / 4294967296);
const pick = (a) => a[Math.floor(rnd() * a.length)];
const int = (a, b) => a + Math.floor(rnd() * (b - a + 1));
const uuid = () => {
  const h = () => Math.floor(rnd() * 16).toString(16);
  const s = Array.from({ length: 32 }, h).join("");
  return `${s.slice(0, 8)}-${s.slice(8, 12)}-4${s.slice(13, 16)}-a${s.slice(17, 20)}-${s.slice(20)}`;
};
const q = (v) => (v === null || v === undefined ? "null" : typeof v === "number" || typeof v === "boolean" ? String(v) : `'${String(v).replace(/'/g, "''")}'`);
const arr = (a, type) => `array[${a.map(q).join(",")}]::${type}[]`;

function dv(body) {
  let s = 0, f = 2;
  for (let i = body.length - 1; i >= 0; i--) { s += Number(body[i]) * f; f = f === 7 ? 2 : f + 1; }
  const r = 11 - (s % 11);
  return r === 11 ? "0" : r === 10 ? "K" : String(r);
}
const usedRuts = new Set();
function rut() {
  for (;;) {
    const body = String(int(15_000_000, 24_999_999));
    if (!usedRuts.has(body)) { usedRuts.add(body); return `${body}-${dv(body)}`; }
  }
}

const out = [];
const sql = (s) => out.push(s);
// Inserts agrupados por tabla (multi-row) para un seed compacto.
const batches = new Map();
const add = (head, values) => {
  if (!batches.has(head)) batches.set(head, []);
  batches.get(head).push(values);
};
const flush = () => {
  for (const [head, rows] of batches) out.push(`insert into ${head} values\n${rows.map((r) => `(${r})`).join(",\n")};`);
  batches.clear();
};

sql(`-- Generado por supabase/seed/generate.mjs — NO editar a mano.
-- Datos ficticios para desarrollo. Idempotente: borra y recrea los datos demo.
set session_replication_role = default;
begin;
delete from public.fight_results; delete from public.fight_participants; delete from public.fight_state_history;
delete from public.fights; delete from public.event_officials; delete from public.event_dates; delete from public.events;
delete from public.organizer_members; delete from public.organizers;
delete from public.gym_memberships; delete from public.gym_admins; delete from public.gym_locations; delete from public.gyms;
delete from public.weight_entries; delete from public.fighter_disciplines; delete from public.fighter_profiles;
delete from private.person_identity; delete from public.identity_verifications; delete from public.people;
delete from public.user_roles;
delete from auth.users where email like '%@demo.recordcl.cl';
`);

// ───────── Cuentas demo (contraseña: Demo1234!) ─────────
const demo = {
  moderador: { id: uuid(), email: "moderador@demo.recordcl.cl", name: "Moderación RecordCL" },
  organizador: { id: uuid(), email: "organizador@demo.recordcl.cl", name: "Camila Organiza" },
  gimnasio: { id: uuid(), email: "gimnasio@demo.recordcl.cl", name: "Rodrigo Dueño" },
  peleador: { id: uuid(), email: "peleador@demo.recordcl.cl", name: "Tomás Peleador" },
};
sql(`-- Cuentas demo. En Supabase se crean con contraseña; en el Postgres local de tests, mínimas.
do $$
declare has_pw boolean := exists (select 1 from information_schema.columns where table_schema='auth' and table_name='users' and column_name='encrypted_password');
begin`);
for (const u of Object.values(demo)) {
  sql(`  if has_pw then
    insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token, email_change_token_new, email_change)
    values ('00000000-0000-0000-0000-000000000000', ${q(u.id)}, 'authenticated', 'authenticated', ${q(u.email)}, extensions.crypt('Demo1234!', extensions.gen_salt('bf')), now(), '{"provider":"email","providers":["email"]}', ${q(JSON.stringify({ full_name: u.name }))}, now(), now(), '', '', '', '');
    execute format('insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at) values (%L::uuid, %L::uuid, %L, %L::jsonb, %L, now(), now(), now())',
      ${q(u.id)}, ${q(u.id)}, ${q(u.id)}, ${q(JSON.stringify({ sub: u.id, email: u.email, email_verified: true }))}, 'email');
  else
    insert into auth.users (id, email, raw_user_meta_data) values (${q(u.id)}, ${q(u.email)}, ${q(JSON.stringify({ full_name: u.name }))});
  end if;`);
}
sql(`end $$;`);
add(`public.user_roles (user_id, role)`, `${q(demo.moderador.id)}, 'moderador'`);
add(`public.user_roles (user_id, role)`, `${q(demo.organizador.id)}, 'organizador'`);
add(`public.user_roles (user_id, role)`, `${q(demo.organizador.id)}, 'oficial'`);
add(`public.user_roles (user_id, role)`, `${q(demo.gimnasio.id)}, 'admin_gimnasio'`);
add(`public.user_roles (user_id, role)`, `${q(demo.gimnasio.id)}, 'entrenador'`);
add(`public.user_roles (user_id, role)`, `${q(demo.peleador.id)}, 'peleador'`);
sql(`update public.profiles set onboarding_done = true, onboarding_step = 99 where id in (${Object.values(demo).map((u) => q(u.id)).join(",")});`);

// ───────── Gimnasios ─────────
const places = [
  ["Región Metropolitana", "Santiago"], ["Región Metropolitana", "Puente Alto"], ["Región Metropolitana", "Maipú"],
  ["Región de Valparaíso", "Viña del Mar"], ["Región del Biobío", "Concepción"], ["Región de Antofagasta", "Antofagasta"],
];
const gyms = [
  { name: "Club Puño de Acero", slug: "puno-de-acero", disc: ["boxeo"], founded: 2004 },
  { name: "Tigre del Sur Muay Thai", slug: "tigre-del-sur", disc: ["muay_thai", "kickboxing"], founded: 2012 },
  { name: "Cordillera MMA", slug: "cordillera-mma", disc: ["mma", "muay_thai", "boxeo"], founded: 2016 },
  { name: "Academia Oleaje", slug: "academia-oleaje", disc: ["kickboxing", "boxeo"], founded: 2009 },
  { name: "Bío Bío Fight Club", slug: "biobio-fight-club", disc: ["mma", "boxeo"], founded: 2018 },
  { name: "Desierto Combat Team", slug: "desierto-combat", disc: ["muay_thai", "mma", "kickboxing"], founded: 2020 },
].map((g, i) => ({ ...g, id: uuid(), region: places[i][0], comuna: places[i][1] }));

for (const g of gyms) {
  add(`public.gyms (id, slug, name, description, founded_year, disciplines, region, comuna, phone, email, socials, status, created_by)`, `${q(g.id)}, ${q(g.slug)}, ${q(g.name)}, ${q(`Gimnasio ficticio de ${g.comuna} para pruebas de RecordCL.`)}, ${g.founded}, ${arr(g.disc, "public.discipline")}, ${q(g.region)}, ${q(g.comuna)}, '+56 9 0000 0000', ${q(`contacto@${g.slug}.demo`)}, ${q(JSON.stringify({ instagram: g.slug.replace(/-/g, "") }))}, 'verificado', ${q(demo.gimnasio.id)}`);
add(`public.gym_locations (gym_id, address, region, comuna)`, `${q(g.id)}, ${q(`Calle Ficticia ${int(100, 9999)}`)}, ${q(g.region)}, ${q(g.comuna)}`);
}
add(`public.gym_admins (gym_id, user_id, permission, is_owner)`, `${q(gyms[0].id)}, ${q(demo.gimnasio.id)}, 'total', true`);

// ───────── Organizadores ─────────
const orgs = [
  { name: "Noche de Guantes Producciones", slug: "noche-de-guantes", kind: "empresa", owner: demo.organizador.id },
  { name: "Liga Austral de Contacto", slug: "liga-austral", kind: "empresa", owner: demo.moderador.id },
  { name: "Ring del Pacífico", slug: "ring-del-pacifico", kind: "persona", owner: demo.gimnasio.id },
].map((o) => ({ ...o, id: uuid() }));
for (const o of orgs) {
  add(`public.organizers (id, slug, name, kind, description, status, owner_id)`, `${q(o.id)}, ${q(o.slug)}, ${q(o.name)}, ${q(o.kind)}, 'Organizador ficticio para pruebas.', 'verificado', ${q(o.owner)}`);
}

// ───────── Peleadores ─────────
const nombresM = ["Tomás", "Matías", "Diego", "Benjamín", "Vicente", "Joaquín", "Martín", "Agustín", "Cristóbal", "Felipe", "Sebastián", "Nicolás", "Ignacio", "Bastián", "Maximiliano", "Lucas", "Gaspar", "Renato", "Álvaro", "Esteban"];
const nombresF = ["Javiera", "Antonia", "Catalina", "Fernanda", "Valentina", "Isidora", "Constanza", "Francisca", "Martina", "Trinidad"];
const apellidos = ["Arancibia", "Bustos", "Cáceres", "Durán", "Escobar", "Fuentealba", "Garrido", "Henríquez", "Ibarra", "Jara", "Leiva", "Molina", "Navarrete", "Orellana", "Pizarro", "Quiroz", "Riquelme", "Saavedra", "Toledo", "Urrutia", "Valdés", "Zamorano", "Alarcón", "Bravo", "Carrasco"];
const apodos = ["El Huracán", "La Roca", "Martillo", "El Zorro", "Relámpago", "La Pantera", "Trueno", "El Cóndor", "Dinamita", "La Cobra", "Torbellino", "El Puma", null, null, null, null];

const plan = [
  ...Array(14).fill(["boxeo"]), ...Array(8).fill(["mma"]), ["mma", "muay_thai"], ["mma", "boxeo"],
  ...Array(8).fill(["kickboxing"]), ...Array(6).fill(["muay_thai"]), ["muay_thai", "kickboxing"], ["muay_thai", "kickboxing"],
];
const gymFor = (d) => gyms.filter((g) => g.disc.includes(d));
const usedNames = new Set();
const fighters = plan.map((discs, i) => {
  const female = i % 4 === 3;
  let full;
  do full = `${pick(female ? nombresF : nombresM)} ${pick(apellidos)} ${pick(apellidos)}`; while (usedNames.has(full));
  usedNames.add(full);
  const weight = female ? int(48, 72) + int(0, 9) / 10 : int(54, 98) + int(0, 9) / 10;
  const height = female ? int(152, 178) : int(162, 194);
  const pro = discs[0] === "boxeo" && i % 5 === 0;
  const gym = pick(gymFor(discs[0]));
  return {
    id: uuid(), full, female, discs, weight, height, reach: height + int(-3, 6), pro,
    nickname: pick(apodos), birth: `${int(1986, 2006)}-${String(int(1, 12)).padStart(2, "0")}-${String(int(1, 28)).padStart(2, "0")}`,
    place: places[gyms.indexOf(gym)], gym, stance: pick(["diestro", "diestro", "diestro", "zurdo", "cambia"]),
    years: int(1, 12), looking: rnd() < 0.35,
  };
});
// El peleador demo es el primero.
fighters[0].userId = demo.peleador.id;
fighters[0].full = "Tomás Peleador Demo";

for (const f of fighters) {
  add(`public.people (id, user_id, full_name, nickname, sex, region, comuna, bio, socials, verification_level, created_by)`, `${q(f.id)}, ${q(f.userId ?? null)}, ${q(f.full)}, ${q(f.nickname)}, ${q(f.female ? "femenino" : "masculino")}, ${q(f.place[0])}, ${q(f.place[1])}, ${q(`Peleador ficticio de ${f.discs.join(" y ").replace("_", " ")}.`)}, '{}', ${q(rnd() < 0.8 ? "identidad" : "sin_verificar")}, ${q(demo.moderador.id)}`);
add(`private.person_identity (person_id, document_type, document_number, birth_date, emergency_contact_name, emergency_contact_phone)`, `${q(f.id)}, 'rut', ${q(rut())}, ${q(f.birth)}, 'Contacto Ficticio', '+56 9 1111 1111'`);
add(`public.fighter_profiles (person_id, height_cm, reach_cm, stance, current_weight_kg, weight_updated_at, looking_for_fight)`, `${q(f.id)}, ${f.height}, ${f.reach}, ${q(f.stance)}, ${f.weight}, now() - interval '${int(1, 60)} days', ${f.looking}`);
add(`public.gym_memberships (gym_id, person_id, is_primary, status, initiated_by, started_on)`, `${q(f.gym.id)}, ${q(f.id)}, true, 'activa', 'peleador', ${q(`20${int(22, 24)}-0${int(1, 9)}-01`)}`);
  for (const d of f.discs) {
    add(`public.fighter_disciplines (person_id, discipline, level, years_experience)`, `${q(f.id)}, ${q(d)}, ${q(f.pro && d === "boxeo" ? "profesional" : "amateur")}, ${f.years}`);
  }
}

// ───────── Eventos y peleas ─────────
const events = [
  { name: "Noche de Guantes I", slug: "noche-de-guantes-1", org: orgs[0], disc: ["boxeo", "kickboxing"], kind: "amateur", dates: ["2026-09-12"], venue: "Gimnasio Municipal Ficticio", place: places[0] },
  { name: "Copa Austral de Contacto", slug: "copa-austral-2026", org: orgs[1], disc: ["mma", "muay_thai"], kind: "mixto", dates: ["2026-10-24"], venue: "Arena Costera Demo", place: places[3] },
  { name: "Ring del Pacífico: Doble Fecha", slug: "ring-del-pacifico-noviembre", org: orgs[2], disc: ["boxeo", "mma", "kickboxing", "muay_thai"], kind: "mixto", dates: ["2026-11-28", "2026-11-29"], venue: "Centro de Eventos Demo", place: places[4] },
  { name: "Noche de Guantes II", slug: "noche-de-guantes-2", org: orgs[0], disc: ["boxeo", "mma", "muay_thai"], kind: "mixto", dates: ["2027-01-23"], venue: "Teatro Ficticio", place: places[0], upcoming: true },
].map((e) => ({ ...e, id: uuid(), dateIds: e.dates.map(() => uuid()) }));

const levelOf = (f, d) => (f.pro && d === "boxeo" ? "profesional" : "amateur");
const methods = ["ko", "tko", "decision_unanime", "decision_unanime", "decision_dividida", "decision_mayoritaria"];

function pairsFor(discipline, used) {
  const pool = fighters.filter((f) => f.discs.includes(discipline) && !used.has(f.id));
  const groups = {};
  for (const f of pool) (groups[`${f.female}-${levelOf(f, discipline)}`] ??= []).push(f);
  const pairs = [];
  for (const g of Object.values(groups)) {
    g.sort((a, b) => a.weight - b.weight);
    for (let i = 0; i + 1 < g.length; i += 2) pairs.push([g[i], g[i + 1]]);
  }
  return pairs;
}

let fightCount = 0;
for (const e of events) {
  add(`public.events (id, organizer_id, slug, name, description, disciplines, kind, format, matchmaking_mode, visibility, tickets_url)`, `${q(e.id)}, ${q(e.org.id)}, ${q(e.slug)}, ${q(e.name)}, 'Evento ficticio para pruebas de RecordCL.', ${arr(e.disc, "public.discipline")}, ${q(e.kind)}, 'cartelera', 'estandar', 'publicado', 'https://example.com/entradas'`);
  e.dates.forEach((d, i) => {
    add(`public.event_dates (id, event_id, starts_at, weigh_in_at, venue_name, address, region, comuna)`, `${q(e.dateIds[i])}, ${q(e.id)}, '${d} 20:00:00-03', '${d} 10:00:00-03', ${q(e.venue)}, ${q(`Av. Inventada ${int(100, 3000)}`)}, ${q(e.place[0])}, ${q(e.place[1])}`);
  });
  if (e.org.owner === demo.organizador.id) {
    add(`public.event_officials (event_id, user_id, role)`, `${q(e.id)}, ${q(demo.organizador.id)}, 'mesa'`);
  }

  e.dates.forEach((d, di) => {
    const used = new Set();
    let order = 0;
    for (const disc of e.disc) {
      for (const [red, blue] of pairsFor(disc, used).slice(0, e.disc.length > 2 ? 2 : 4)) {
        used.add(red.id); used.add(blue.id);
        const id = uuid();
        order++;
        fightCount++;
        const level = levelOf(red, disc);
        const isTitle = order === 1 && !e.upcoming && di === 0;
        const isExhibition = !isTitle && rnd() < 0.08;
        const status = e.upcoming ? "confirmada" : "oficial";
        const contracted = Math.round(((red.weight + blue.weight) / 2) * 10) / 10;
        add(`public.fights (id, origin, verification, event_date_id, fought_on, discipline, level, weight_class_id, contracted_weight_kg, rounds, round_minutes, is_title, title_name, is_exhibition, status, bout_order, created_by)`, `${q(id)}, 'plataforma', 'verificada', ${q(e.dateIds[di])}, ${q(d)}, ${q(disc)}, ${q(level)}, (public.weight_class_for(${q(disc)}, ${q(level)}, ${q(red.female ? "femenino" : "masculino")}, ${contracted})).id, ${contracted}, ${level === "profesional" ? 6 : 3}, ${disc === "boxeo" ? 3 : disc === "mma" ? 5 : 3}, ${isTitle}, ${q(isTitle ? `Cinturón ${e.name}` : null)}, ${isExhibition}, ${q(status)}, ${order}, ${q(e.org.owner)}`);
add(`public.fight_participants (fight_id, corner, person_id, weigh_in_kg, made_weight)`, `${q(id)}, 'rojo', ${q(red.id)}, ${e.upcoming ? "null" : red.weight}, ${e.upcoming ? "null" : "true"}`);
add(`public.fight_participants (fight_id, corner, person_id, weigh_in_kg, made_weight)`, `${q(id)}, 'azul', ${q(blue.id)}, ${e.upcoming ? "null" : blue.weight}, ${e.upcoming ? "null" : "true"}`);
        if (!e.upcoming) {
          const roll = rnd();
          const outcome = roll < 0.06 ? "empate" : roll < 0.1 ? "sin_decision" : roll < 0.13 ? "wo" : "victoria";
          const winner = outcome === "victoria" || outcome === "wo" ? pick(["rojo", "azul"]) : null;
          const method = outcome === "victoria" ? (disc === "mma" && rnd() < 0.3 ? "sumision" : pick(methods)) : null;
          const early = method && ["ko", "tko", "sumision"].includes(method);
          add(`public.fight_results (fight_id, outcome, winner_corner, method, end_round, end_time, loaded_by, loaded_at, review_until, official_at)`, `${q(id)}, ${q(outcome)}, ${q(winner)}, ${q(method)}, ${early ? int(1, 3) : "null"}, ${early ? q(`00:0${int(0, 2)}:${String(int(5, 59)).padStart(2, "0")}`) : "null"}, ${q(e.org.owner)}, '${d} 23:30:00-03', '${d} 23:30:00-03'::timestamptz + interval '72 hours', '${d} 23:30:00-03'::timestamptz + interval '72 hours'`);
        }
      }
    }
  });
}

// ───────── Peleas declaradas (historial previo a la app) ─────────
// Un veterano con muchas peleas (para mostrar desigualdad) y algunas verificadas por moderador.
const veteran = fighters.find((f) => f.discs[0] === "boxeo" && !f.female && !f.pro && f !== fighters[0]);
const declaredFor = [[veteran, 12], [fighters.find((f) => f.discs[0] === "mma" && !f.female), 4], [fighters[0], 3]];
for (const [f, n] of declaredFor) {
  for (let i = 0; i < n; i++) {
    const id = uuid();
    const disc = f.discs[0];
    const verified = i < Math.floor(n / 3);
    const roll = rnd();
    fightCount++;
    add(`public.fights (id, origin, verification, fought_on, discipline, level, rounds, status, declared_event_name, evidence_url, created_by)`, `${q(id)}, 'declarada', ${q(verified ? "verificada" : "declarada")}, ${q(`20${int(16, 23)}-${String(int(1, 12)).padStart(2, "0")}-15`)}, ${q(disc)}, 'amateur', 3, 'oficial', ${q(`Velada ficticia ${int(1, 40)}`)}, ${verified ? q("https://example.com/video") : "null"}, ${q(f.userId ?? demo.moderador.id)}`);
add(`public.fight_participants (fight_id, corner, person_id, opponent_name)`, `${q(id)}, 'rojo', ${q(f.id)}, null`);
add(`public.fight_participants (fight_id, corner, person_id, opponent_name)`, `${q(id)}, 'azul', null, ${q(`${pick(nombresM)} ${pick(apellidos)}`)}`);
add(`public.fight_results (fight_id, outcome, winner_corner, method)`, `${q(id)}, 'victoria', ${q(roll < 0.8 ? "rojo" : "azul")}, ${q(pick(methods))}`);
  }
}

flush();
sql(`commit;`);
console.log(out.join("\n"));
console.error(`seed: ${fighters.length} peleadores, ${gyms.length} gimnasios, ${orgs.length} organizadores, ${events.length} eventos, ${fightCount} peleas`);
