-- test: anónimo NO puede leer el esquema privado (RUT, fecha de nacimiento)
select test.login(null);
select test.throws('select * from private.person_identity', 'anon sin acceso a private');
-- test: usuario autenticado tampoco puede leer el esquema privado
select test.login(test.uid('peleador@demo.recordcl.cl'));
select test.throws('select * from private.person_identity', 'authenticated sin acceso a private');
-- test: anónimo ve perfiles públicos, eventos publicados y récords
select test.login(null);
select test.ok((select count(*) from public.people) >= 40, 'people visibles');
select test.ok((select count(*) from public.events) = 4, 'eventos publicados');
select test.ok((select count(*) from public.fighter_records) > 0, 'récords visibles');
select test.ok(public.person_age((select id from public.people limit 1)) between 18 and 45, 'solo la edad es pública');
-- test: anónimo no ve eventos en borrador
select test.logout();
update public.events set visibility = 'borrador' where slug = 'noche-de-guantes-2';
select test.login(null);
select test.eq((select count(*)::int from public.events where slug = 'noche-de-guantes-2'), 0, 'borrador oculto');
select test.eq((select count(*)::int from public.fights f join public.event_dates ed on ed.id = f.event_date_id join public.events e on e.id = ed.event_id where e.slug = 'noche-de-guantes-2'), 0, 'peleas de un borrador ocultas');
-- test: el organizador sí ve su borrador
select test.logout();
update public.events set visibility = 'borrador' where slug = 'noche-de-guantes-2';
select test.login(test.uid('organizador@demo.recordcl.cl'));
select test.eq((select count(*)::int from public.events where slug = 'noche-de-guantes-2'), 1, 'organizador ve su borrador');
-- test: nadie escribe peleas ni resultados directo desde la API
select test.login(test.uid('organizador@demo.recordcl.cl'));
select test.throws($$ insert into public.fight_results (fight_id, outcome) values ((select id from public.fights limit 1), 'empate') $$, 'insert resultado');
select test.throws($$ update public.fight_results set winner_corner = 'azul' $$, 'editar resultado');
select test.throws($$ update public.fights set status = 'oficial' $$, 'cambiar estado');
-- test: un peleador no puede autoverificarse ni cambiar su vínculo
select test.login(test.uid('peleador@demo.recordcl.cl'));
select test.throws($$ update public.people set verification_level = 'identidad' where user_id = auth.uid() $$, 'autoverificación');
select test.throws($$ update public.people set user_id = null where user_id = auth.uid() $$, 'desvincular');
update public.people set nickname = 'Nuevo Apodo' where user_id = auth.uid();
select test.eq((select nickname from public.people where user_id = auth.uid()), 'Nuevo Apodo', 'sí edita su apodo');
-- test: no puede editar el perfil de otra persona (RLS filtra sin error)
select test.login(test.uid('peleador@demo.recordcl.cl'));
update public.people set nickname = 'Hackeado' where user_id is distinct from auth.uid();
select test.eq((select count(*)::int from public.people where nickname = 'Hackeado'), 0, 'sin cambios ajenos');
-- test: roles: puede activar peleador/organizador, NO moderador ni oficial
select test.login(test.uid('gimnasio@demo.recordcl.cl'));
select public.activate_role('organizador');
select test.ok(public.has_role('organizador'), 'activó organizador');
select test.throws($$ select public.activate_role('moderador') $$, 'no se autoasigna moderador');
select test.throws($$ select public.activate_role('oficial') $$, 'no se autoasigna oficial');
select test.throws($$ insert into public.user_roles (user_id, role) values (auth.uid(), 'moderador') $$, 'insert directo de rol');
select test.throws($$ select public.grant_role(auth.uid(), 'moderador') $$, 'grant_role sin ser moderador');
-- test: activar peleador crea la ficha de persona
select test.logout();
insert into auth.users (id, email, raw_user_meta_data) values ('00000000-0000-4000-a000-000000000001', 'nuevo@test.cl', '{"full_name":"Usuario Nuevo"}');
select test.login('00000000-0000-4000-a000-000000000001');
select test.eq((select display_name from public.profiles where id = auth.uid()), 'Usuario Nuevo', 'perfil creado por trigger');
select public.activate_role('peleador');
select test.ok(public.my_person_id() is not null, 'persona creada');
-- test: cargar RUT propio; duplicado ⇒ flujo de reclamo; el RUT nunca se devuelve
select test.logout();
insert into auth.users (id, email) values ('00000000-0000-4000-a000-000000000002', 'otro@test.cl');
select test.login('00000000-0000-4000-a000-000000000002');
select public.set_my_identity('rut', '12345678-5', 'CL', '1995-04-10');
select test.eq(public.person_age(public.my_person_id()) >= 31, true, 'edad calculada');
select test.logout();
insert into auth.users (id, email) values ('00000000-0000-4000-a000-000000000003', 'impostor@test.cl');
select test.login('00000000-0000-4000-a000-000000000003');
select test.throws($$ select public.set_my_identity('rut', '12345678-5') $$, 'RUT ya usado por otra persona');
select test.throws($$ select public.set_my_identity('rut', '12345678-9') $$, 'RUT con DV inválido');
-- test: verificaciones de identidad: solo propias, y no puede aprobarse a sí mismo
select test.login(test.uid('peleador@demo.recordcl.cl'));
insert into public.identity_verifications (person_id, doc_front_path) values (public.my_person_id(), 'x/front.jpg');
select test.throws($$ insert into public.identity_verifications (person_id, status) values (public.my_person_id(), 'verificado') $$, 'no se crea ya verificada');
select test.throws($$ update public.identity_verifications set status = 'verificado' $$, 'no se autoaprueba');
select test.login(test.uid('gimnasio@demo.recordcl.cl'));
select test.eq((select count(*)::int from public.identity_verifications), 0, 'no ve verificaciones ajenas');
-- test: moderador ve la auditoría; otros no
select test.logout();
select public.log_audit('test', 'x', '1');
select test.login(test.uid('peleador@demo.recordcl.cl'));
select test.eq((select count(*)::int from public.audit_log), 0, 'peleador no ve auditoría');
select test.login(test.uid('moderador@demo.recordcl.cl'));
select test.ok((select count(*) from public.audit_log) >= 1, 'moderador ve auditoría');
-- test: nadie puede escribir en la auditoría desde la API
select test.login(test.uid('peleador@demo.recordcl.cl'));
select test.throws($$ select public.log_audit('falso', 'x', '1') $$, 'log_audit no invocable');
select test.login(null);
select test.throws($$ select public.log_audit('falso', 'x', '1') $$, 'log_audit no invocable por anon');
-- test: anónimo no puede invocar acciones de cuenta
select test.login(null);
select test.throws($$ select public.activate_role('peleador') $$, 'activate_role anon');
select test.throws($$ select public.set_my_identity('rut', '12345678-5') $$, 'set_my_identity anon');
select test.throws($$ select public.grant_role(gen_random_uuid(), 'moderador') $$, 'grant_role anon');
