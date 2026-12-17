-- test: RUT válido con DV numérico y K
select test.ok(public.is_valid_rut('12345678-5'), '12345678-5');
select test.ok(public.is_valid_rut('10000013-K'), '10000013-K');
select test.ok(public.is_valid_rut('7000000-8'), '7 dígitos');
-- test: RUT inválido
select test.ok(not public.is_valid_rut('12345678-9'), 'DV incorrecto');
select test.ok(not public.is_valid_rut('12.345.678-5'), 'con puntos no es formato normalizado');
select test.ok(not public.is_valid_rut('01234567-8'), 'cero a la izquierda');
select test.ok(not public.is_valid_rut(null), 'null');
-- test: la tabla rechaza un RUT con DV incorrecto
select test.throws($$ insert into private.person_identity (person_id, document_type, document_number)
  values ((select id from public.people limit 1 offset 5), 'rut', '12345678-9') $$, 'check rut_valido');
-- test: RUT único en la plataforma
insert into public.people (id, full_name) values ('00000000-0000-4000-a000-0000000000aa', 'Persona Duplicada');
select test.throws($$ insert into private.person_identity (person_id, document_type, document_number)
  values ('00000000-0000-4000-a000-0000000000aa', 'rut', (select document_number from private.person_identity limit 1)) $$,
  'documento duplicado');
