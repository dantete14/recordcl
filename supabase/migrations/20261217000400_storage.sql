-- RecordCL · Fase 0 · Storage: bucket público (fotos, logos, afiches) y privado (carnets, documentos, certificados)
-- Convención de rutas: <auth.uid()>/<carpeta>/<archivo>. El primer segmento es el dueño.
do $$
begin
  if not exists (select 1 from information_schema.schemata where schema_name = 'storage') then
    raise notice 'Sin esquema storage (entorno local de pruebas): se omite.';
    return;
  end if;

  insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  values
    ('public', 'public', true, 5 * 1024 * 1024, array['image/jpeg', 'image/png', 'image/webp']),
    ('private', 'private', false, 10 * 1024 * 1024, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
  on conflict (id) do nothing;

  -- Público: lectura libre (el bucket es público); cada uno sube/borra solo en su carpeta.
  execute $p$ create policy "public: subir en mi carpeta" on storage.objects for insert to authenticated
    with check (bucket_id = 'public' and (storage.foldername(name))[1] = auth.uid()::text) $p$;
  execute $p$ create policy "public: reemplazar en mi carpeta" on storage.objects for update to authenticated
    using (bucket_id = 'public' and (storage.foldername(name))[1] = auth.uid()::text) $p$;
  execute $p$ create policy "public: borrar en mi carpeta" on storage.objects for delete to authenticated
    using (bucket_id = 'public' and (storage.foldername(name))[1] = auth.uid()::text) $p$;

  -- Privado: el dueño sube y ve lo suyo. Moderadores NO leen directo: usan una Edge Function
  -- que registra el acceso en document_access_log y entrega una URL firmada de corta duración (Fase 1).
  execute $p$ create policy "private: subir en mi carpeta" on storage.objects for insert to authenticated
    with check (bucket_id = 'private' and (storage.foldername(name))[1] = auth.uid()::text) $p$;
  execute $p$ create policy "private: ver lo mío" on storage.objects for select to authenticated
    using (bucket_id = 'private' and (storage.foldername(name))[1] = auth.uid()::text) $p$;
end $$;
