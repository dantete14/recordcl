-- Helpers de test (solo local).
create schema if not exists test;
grant usage on schema test to anon, authenticated;
create or replace function test.ok(cond boolean, msg text) returns void language plpgsql as $$
begin
  if cond is not true then raise exception 'FALLÓ: %', msg; end if;
end $$;
create or replace function test.eq(actual anyelement, expected anyelement, msg text) returns void language plpgsql as $$
begin
  if actual is distinct from expected then raise exception 'FALLÓ: % (esperado %, obtenido %)', msg, expected, actual; end if;
end $$;
-- Ejecuta sql y exige que falle.
create or replace function test.throws(sql text, msg text) returns void language plpgsql as $$
begin
  begin
    execute sql;
  exception when others then
    return;
  end;
  raise exception 'FALLÓ (debía dar error): %', msg;
end $$;
-- Actuar como un usuario (o anónimo si uid es null).
create or replace function test.login(uid uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', coalesce(uid::text, ''), true);
  if uid is null then execute 'set local role anon'; else execute 'set local role authenticated'; end if;
end $$;
create or replace function test.logout() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claim.sub', '', true);
end $$;
create or replace function test.uid(p_email text) returns uuid language sql stable security definer
as $$ select id from auth.users where email = p_email $$;
grant execute on all functions in schema test to anon, authenticated;
