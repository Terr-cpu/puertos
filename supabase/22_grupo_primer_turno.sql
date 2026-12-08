-- ════════════════════════════════════════════════════════════════════════════
--  22 · «Hermanos y formaciones»: fecha del primer turno de cada hermano, para
--  saber si entró en el grupo después de una formación (entonces no «faltó» a
--  ella: está pendiente de recibirla). Misma función que 21_grupo_datos.sql con
--  la columna primer_turno al final.
--
--  Cambia lo que devuelve grupo_voluntarios(), así que hay que borrarla y crearla
--  de nuevo. Requiere 18, 20 y 21.
--  Se puede ejecutar más de una vez.
-- ════════════════════════════════════════════════════════════════════════════

drop function if exists public.grupo_voluntarios();

create function public.grupo_voluntarios()
returns table (id uuid, nombre text, tiene_llave boolean, activo boolean, desde timestamptz,
               ultimo_turno date, n_formaciones int, ultima_formacion date,
               telefono text, idiomas text[], congregacion text, sirve_de text[], primer_turno date)
language plpgsql stable
security definer
set search_path = public
as $$
begin
  if not (public.es_admin() or public.es_gestor_grupo()) then
    raise exception 'No autorizado';
  end if;
  return query
    select v.id, v.nombre, v.tiene_llave, v.activo, v.creado_en,
           (select max(x.fecha) from (
              select h.fecha::date as fecha from public.historial h where h.voluntario_id = v.id and h.fecha::date <= current_date
              union all
              select a.fecha::date from public.historial_archivo a where a.voluntario_id = v.id) x),
           (select count(*)::int from public.formacion_asistentes fa where fa.voluntario_id = v.id),
           (select max(f.fecha) from public.formacion_asistentes fa join public.formaciones f on f.id = fa.formacion_id where fa.voluntario_id = v.id),
           v.telefono, v.idiomas, v.congregacion, v.sirve_de,
           (select min(x.fecha) from (
              select h.fecha::date as fecha from public.historial h where h.voluntario_id = v.id
              union all
              select a.fecha::date from public.historial_archivo a where a.voluntario_id = v.id) x)
    from public.voluntarios v
    order by v.nombre;
end;
$$;
revoke execute on function public.grupo_voluntarios() from public, anon;
grant  execute on function public.grupo_voluntarios() to authenticated;

-- Para que la API vea el cambio en seguida:
notify pgrst, 'reload schema';

