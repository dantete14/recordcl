-- RecordCL · Fase 0 · Endurecimiento según el linter de Supabase.

-- search_path fijo en todas las funciones.
alter function public.set_updated_at() set search_path = public;
alter function public.fight_transition_allowed(public.fight_status, public.fight_status) set search_path = public;

-- Acciones que solo tienen sentido con sesión iniciada: fuera del alcance de "anon".
-- (Además ya validan auth.uid() por dentro.)
revoke execute on function public.activate_role(public.app_role) from public, anon;
revoke execute on function public.deactivate_role(public.app_role) from public, anon;
revoke execute on function public.ensure_my_person() from public, anon;
revoke execute on function public.grant_role(uuid, public.app_role) from public, anon;
revoke execute on function public.set_my_identity(public.document_type, text, text, date, text, text) from public, anon;
grant execute on function public.activate_role(public.app_role) to authenticated;
grant execute on function public.deactivate_role(public.app_role) to authenticated;
grant execute on function public.ensure_my_person() to authenticated;
grant execute on function public.grant_role(uuid, public.app_role) to authenticated;
grant execute on function public.set_my_identity(public.document_type, text, text, date, text, text) to authenticated;

-- Nota: has_role, is_moderator, my_person_id, is_gym_admin, is_organizer_member, can_manage_event,
-- is_event_official, event_is_public y can_read_fight quedan ejecutables por anon/authenticated
-- a propósito: las políticas RLS las invocan con el rol de quien consulta. Solo responden
-- sí/no sobre el propio usuario o sobre datos ya públicos. person_age es pública (solo la edad).
