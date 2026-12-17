-- test: transiciones válidas de la máquina de estados
select test.ok(public.fight_transition_allowed('propuesta', 'invitaciones_enviadas'), 'propuesta -> invitaciones');
select test.ok(public.fight_transition_allowed('en_revision', 'oficial'), 'revisión -> oficial');
select test.ok(public.fight_transition_allowed('en_revision', 'en_disputa'), 'revisión -> disputa');
select test.ok(public.fight_transition_allowed('confirmada', 'cancelada'), 'confirmada -> cancelada');
select test.ok(public.fight_transition_allowed('aceptada', 'propuesta'), 'cambio de oponente');
-- test: transiciones inválidas
select test.ok(not public.fight_transition_allowed('propuesta', 'oficial'), 'no se salta a oficial');
select test.ok(not public.fight_transition_allowed('oficial', 'cancelada'), 'una oficial no se cancela');
select test.ok(not public.fight_transition_allowed('resultado_cargado', 'oficial'), 'no se salta la revisión de 72 h');
-- test: el trigger bloquea saltos y registra el historial
do $$
declare f uuid;
begin
  insert into public.fights (event_date_id, fought_on, discipline, level, status)
  values ((select id from public.event_dates limit 1), '2027-01-23', 'boxeo', 'amateur', 'propuesta') returning id into f;
  update public.fights set status = 'invitaciones_enviadas' where id = f;
  perform test.eq((select count(*)::int from public.fight_state_history where fight_id = f), 2, 'historial: creación + cambio');
  begin
    update public.fights set status = 'oficial' where id = f;
    raise exception 'FALLÓ: permitió saltar a oficial';
  exception when sqlstate '22023' then null;
  end;
end $$;
