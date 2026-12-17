-- Arma un escenario controlado con dos personas nuevas y verifica el cálculo del récord.
-- test: récord se calcula desde las peleas oficiales y separa por disciplina y nivel
do $$
declare a uuid; b uuid; ev uuid; ed uuid; f uuid; org uuid;
begin
  select id into org from public.organizers limit 1;
  insert into public.people (full_name, sex) values ('Persona Test A', 'masculino') returning id into a;
  insert into public.people (full_name, sex) values ('Persona Test B', 'masculino') returning id into b;
  insert into public.events (organizer_id, slug, name, disciplines, visibility) values (org, 'evento-test', 'Evento test', '{boxeo,mma}', 'publicado') returning id into ev;
  insert into public.event_dates (event_id, starts_at, venue_name) values (ev, '2026-05-01 20:00-04', 'X') returning id into ed;

  -- 1) A gana por KO (boxeo amateur)
  insert into public.fights (event_date_id, fought_on, discipline, level, status) values (ed, '2026-05-01', 'boxeo', 'amateur', 'oficial') returning id into f;
  insert into public.fight_participants (fight_id, corner, person_id) values (f, 'rojo', a), (f, 'azul', b);
  insert into public.fight_results (fight_id, outcome, winner_corner, method) values (f, 'victoria', 'rojo', 'ko');
  -- 2) Empate (boxeo amateur)
  insert into public.fights (event_date_id, fought_on, discipline, level, status) values (ed, '2026-05-01', 'boxeo', 'amateur', 'oficial') returning id into f;
  insert into public.fight_participants (fight_id, corner, person_id) values (f, 'rojo', a), (f, 'azul', b);
  insert into public.fight_results (fight_id, outcome) values (f, 'empate');
  -- 3) Sin decisión (boxeo amateur)
  insert into public.fights (event_date_id, fought_on, discipline, level, status) values (ed, '2026-05-01', 'boxeo', 'amateur', 'oficial') returning id into f;
  insert into public.fight_participants (fight_id, corner, person_id) values (f, 'rojo', a), (f, 'azul', b);
  insert into public.fight_results (fight_id, outcome) values (f, 'sin_decision');
  -- 4) Exhibición: no suma
  insert into public.fights (event_date_id, fought_on, discipline, level, status, is_exhibition) values (ed, '2026-05-01', 'boxeo', 'amateur', 'oficial', true) returning id into f;
  insert into public.fight_participants (fight_id, corner, person_id) values (f, 'rojo', a), (f, 'azul', b);
  insert into public.fight_results (fight_id, outcome, winner_corner, method) values (f, 'victoria', 'azul', 'decision_unanime');
  -- 5) W.O.: B no se presentó. No suma; queda como no presentación de B.
  insert into public.fights (event_date_id, fought_on, discipline, level, status) values (ed, '2026-05-01', 'boxeo', 'amateur', 'oficial') returning id into f;
  insert into public.fight_participants (fight_id, corner, person_id) values (f, 'rojo', a), (f, 'azul', b);
  insert into public.fight_results (fight_id, outcome, winner_corner) values (f, 'wo', 'rojo');
  -- 6) Resultado cargado pero aún en revisión: NO cuenta
  insert into public.fights (event_date_id, fought_on, discipline, level, status) values (ed, '2026-05-01', 'boxeo', 'amateur', 'en_revision') returning id into f;
  insert into public.fight_participants (fight_id, corner, person_id) values (f, 'rojo', a), (f, 'azul', b);
  insert into public.fight_results (fight_id, outcome, winner_corner, method) values (f, 'victoria', 'azul', 'ko');
  -- 7) MMA amateur: B gana por sumisión (otra disciplina)
  insert into public.fights (event_date_id, fought_on, discipline, level, status) values (ed, '2026-05-01', 'mma', 'amateur', 'oficial') returning id into f;
  insert into public.fight_participants (fight_id, corner, person_id) values (f, 'rojo', a), (f, 'azul', b);
  insert into public.fight_results (fight_id, outcome, winner_corner, method) values (f, 'victoria', 'azul', 'sumision');
  -- 8) Boxeo PRO: A gana (otro nivel)
  insert into public.fights (event_date_id, fought_on, discipline, level, status) values (ed, '2026-05-01', 'boxeo', 'profesional', 'oficial') returning id into f;
  insert into public.fight_participants (fight_id, corner, person_id) values (f, 'rojo', a), (f, 'azul', b);
  insert into public.fight_results (fight_id, outcome, winner_corner, method) values (f, 'victoria', 'rojo', 'decision_dividida');
  -- 9) Declarada (historial) de A, antigua: victoria
  insert into public.fights (origin, verification, fought_on, discipline, level, status) values ('declarada', 'declarada', '2020-03-01', 'boxeo', 'amateur', 'oficial') returning id into f;
  insert into public.fight_participants (fight_id, corner, person_id, opponent_name) values (f, 'rojo', a, null), (f, 'azul', null, 'Rival sin cuenta');
  insert into public.fight_results (fight_id, outcome, winner_corner, method) values (f, 'victoria', 'rojo', 'tko');

  perform set_config('t.a', a::text, true);
  perform set_config('t.b', b::text, true);
end $$;

select test.eq((r.wins, r.losses, r.draws, r.no_contests, r.ko_wins, r.verified_fights, r.declared_fights, r.exhibitions, r.no_shows)::text,
               '(2,0,1,1,2,3,1,1,0)', 'A boxeo amateur: 2-0-1 (1 NC), 2 KO/TKO, 3 verificadas, 1 declarada, 1 exhibición')
from public.fighter_record(current_setting('t.a')::uuid, 'boxeo', 'amateur') r;

select test.eq((r.wins, r.losses, r.draws, r.no_contests, r.ko_wins, r.no_shows)::text, '(0,1,1,1,0,1)',
               'B boxeo amateur: 0-1-1 (1 NC), 1 no presentación; la exhibición ganada no suma')
from public.fighter_record(current_setting('t.b')::uuid, 'boxeo', 'amateur') r;

select test.eq((r.wins, r.losses)::text, '(0,1)', 'A en MMA es aparte')
from public.fighter_record(current_setting('t.a')::uuid, 'mma', 'amateur') r;

select test.eq((r.wins, r.losses)::text, '(1,0)', 'A en boxeo profesional es aparte')
from public.fighter_record(current_setting('t.a')::uuid, 'boxeo', 'profesional') r;

-- test: filtro por rango de fechas
select test.eq(r.wins, 1, 'solo 2026: excluye la declarada de 2020')
from public.fighter_record((select person_id from public.fighter_fight_lines where opponent_name = 'Rival sin cuenta' limit 1), 'boxeo', 'amateur', '2026-01-01', '2026-12-31') r
where false;  -- (sin escenario en este bloque; se cubre abajo)
do $$
declare a uuid; f uuid;
begin
  insert into public.people (full_name) values ('Persona Fechas') returning id into a;
  insert into public.fights (origin, verification, fought_on, discipline, level, status) values ('declarada', 'declarada', '2020-03-01', 'kickboxing', 'amateur', 'oficial') returning id into f;
  insert into public.fight_participants (fight_id, corner, person_id, opponent_name) values (f, 'rojo', a, null), (f, 'azul', null, 'X');
  insert into public.fight_results (fight_id, outcome, winner_corner, method) values (f, 'victoria', 'rojo', 'ko');
  insert into public.fights (origin, verification, fought_on, discipline, level, status) values ('declarada', 'declarada', '2026-03-01', 'kickboxing', 'amateur', 'oficial') returning id into f;
  insert into public.fight_participants (fight_id, corner, person_id, opponent_name) values (f, 'rojo', a, null), (f, 'azul', null, 'Y');
  insert into public.fight_results (fight_id, outcome, winner_corner, method) values (f, 'victoria', 'azul', 'ko');
  perform test.eq((select (wins, losses)::text from public.fighter_record(a, 'kickboxing', 'amateur')), '(1,1)', 'todo el historial');
  perform test.eq((select (wins, losses)::text from public.fighter_record(a, 'kickboxing', 'amateur', '2026-01-01', null)), '(0,1)', 'desde 2026');
  perform test.eq((select (wins, losses)::text from public.fighter_record(a, 'kickboxing', 'amateur', null, '2025-12-31')), '(1,0)', 'hasta 2025');
end $$;

-- test: la vista resumen coincide con la función para todos los peleadores del seed
select test.eq(count(*)::int, 0, 'fighter_records = fighter_record() para cada persona/disciplina/nivel')
from public.fighter_records v
cross join lateral public.fighter_record(v.person_id, v.discipline, v.level) r
where (v.wins, v.losses, v.draws, v.no_contests, v.ko_wins, v.verified_fights, v.declared_fights, v.no_shows)
   is distinct from (r.wins, r.losses, r.draws, r.no_contests, r.ko_wins, r.verified_fights, r.declared_fights, r.no_shows);

-- test: cada pelea queda atribuida al gimnasio vigente en su fecha
do $$
declare p uuid; g1 uuid; g2 uuid; ev uuid; ed uuid; f1 uuid; f2 uuid; opp uuid;
begin
  select id into g1 from public.gyms order by slug limit 1;
  select id into g2 from public.gyms order by slug desc limit 1;
  insert into public.people (full_name) values ('Persona Cambio Gym') returning id into p;
  insert into public.people (full_name) values ('Rival Cambio Gym') returning id into opp;
  insert into public.gym_memberships (gym_id, person_id, status, initiated_by, started_on, ended_on) values (g1, p, 'finalizada', 'peleador', '2025-01-01', '2026-02-28');
  insert into public.gym_memberships (gym_id, person_id, status, initiated_by, started_on) values (g2, p, 'activa', 'peleador', '2026-03-01');
  select ed.id into ed from public.event_dates ed limit 1;
  insert into public.fights (event_date_id, fought_on, discipline, level, status) values (ed, '2026-01-15', 'boxeo', 'amateur', 'oficial') returning id into f1;
  insert into public.fight_participants (fight_id, corner, person_id) values (f1, 'rojo', p), (f1, 'azul', opp);
  insert into public.fights (event_date_id, fought_on, discipline, level, status) values (ed, '2026-06-15', 'boxeo', 'amateur', 'oficial') returning id into f2;
  insert into public.fight_participants (fight_id, corner, person_id) values (f2, 'rojo', p), (f2, 'azul', opp);
  perform test.eq((select gym_id from public.fight_participants where fight_id = f1 and corner = 'rojo'), g1, 'pelea de enero -> gimnasio anterior');
  perform test.eq((select gym_id from public.fight_participants where fight_id = f2 and corner = 'rojo'), g2, 'pelea de junio -> gimnasio actual');
end $$;

-- test: el seed tiene datos vivos
select test.ok((select count(*) from public.people) >= 40, '40 peleadores');
select test.ok((select count(*) from public.gyms) = 6, '6 gimnasios');
select test.ok((select count(*) from public.organizers) = 3, '3 organizadores');
select test.ok((select count(*) from public.events) = 4, '4 eventos');
select test.ok((select count(*) from public.fight_results) >= 20, 'resultados cargados');
select test.ok((select count(*) from public.fighter_records where wins + losses > 0) >= 25, 'récords calculados');
