-- ══════════════════════════════════════════════════════════════
--  18 · Hermanos y formaciones (para quien ayuda en la coordinación)
--  ────────────────────────────────────────────────────────────
--  · voluntarios.gestiona_grupo: lo marca el administrador en la ficha del
--    voluntario (planificador → Voluntarios → ficha). Quien lo tiene ve en su
--    menú "👥 Hermanos y formaciones": la lista del grupo y las formaciones.
--  · formaciones + formacion_asistentes: cada formación (fecha, tema, notas) y
--    quién la recibió.
--  · grupo_voluntarios(): la lista del grupo con su última formación y su último
--    turno. Sin correos. Solo para el admin o quien tenga gestiona_grupo.
--
--  Cómo ejecutarlo: Supabase → SQL Editor → pegar todo → Run. Se puede repetir.
-- ══════════════════════════════════════════════════════════════

alter table public.voluntarios add column if not exists gestiona_grupo boolean not null default false;

-- ¿El que ha entrado ayuda en la coordinación?
create or replace function public.es_gestor_grupo()
returns boolean
language sql stable
security definer
set search_path = public
as $$
  select coalesce((select v.gestiona_grupo from public.voluntarios v where v.id = public.mi_voluntario_id()), false)
$$;
revoke execute on function public.es_gestor_grupo() from public, anon;
grant  execute on function public.es_gestor_grupo() to authenticated;

-- Un voluntario no puede darse a sí mismo este permiso: se añade gestiona_grupo a lo que
-- no puede cambiar en su ficha (mismo trigger de 14_cerrar_bd.sql, con esa columna más).
create or replace function public.voluntarios_solo_topes()
returns trigger
language plpgsql
as $$
begin
  if auth.role() is distinct from 'authenticated' or public.es_admin() then
    return new;
  end if;
  if (new.id, new.nombre, new.tiene_llave, new.activo, new.email, new.creado_en, new.gestiona_grupo)
     is distinct from (old.id, old.nombre, old.tiene_llave, old.activo, old.email, old.creado_en, old.gestiona_grupo) then
    raise exception 'Solo puedes cambiar cuántos sábados y domingos puedes hacer';
  end if;
  if new.dispo_habilitada and not coalesce(old.dispo_habilitada, false) then
    raise exception 'Solo el coordinador puede habilitar el cambio de disponibilidad';
  end if;
  return new;
end;
$$;

-- Formaciones
create table if not exists public.formaciones (
  id         bigint generated always as identity primary key,
  fecha      date not null,
  tema       text not null,
  notas      text,
  creado_por text,                       -- nombre de quien la registró
  creado_en  timestamptz not null default now()
);
create table if not exists public.formacion_asistentes (
  formacion_id  bigint not null references public.formaciones(id) on delete cascade,
  voluntario_id uuid   not null references public.voluntarios(id) on delete cascade,
  primary key (formacion_id, voluntario_id)
);
create index if not exists formacion_asistentes_vol_idx on public.formacion_asistentes (voluntario_id);

alter table public.formaciones          enable row level security;
alter table public.formacion_asistentes enable row level security;
drop policy if exists admin_todo  on public.formaciones;
drop policy if exists gestor_todo on public.formaciones;
create policy admin_todo  on public.formaciones for all to authenticated using (public.es_admin()) with check (public.es_admin());
create policy gestor_todo on public.formaciones for all to authenticated using (public.es_gestor_grupo()) with check (public.es_gestor_grupo());
drop policy if exists admin_todo  on public.formacion_asistentes;
drop policy if exists gestor_todo on public.formacion_asistentes;
create policy admin_todo  on public.formacion_asistentes for all to authenticated using (public.es_admin()) with check (public.es_admin());
create policy gestor_todo on public.formacion_asistentes for all to authenticated using (public.es_gestor_grupo()) with check (public.es_gestor_grupo());

-- La lista del grupo (sin correos), con su última formación y su último turno
create or replace function public.grupo_voluntarios()
returns table (id uuid, nombre text, tiene_llave boolean, activo boolean, desde timestamptz,
               ultimo_turno date, n_formaciones int, ultima_formacion date)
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
           (select max(f.fecha) from public.formacion_asistentes fa join public.formaciones f on f.id = fa.formacion_id where fa.voluntario_id = v.id)
    from public.voluntarios v
    order by v.nombre;
end;
$$;
revoke execute on function public.grupo_voluntarios() from public, anon;
grant  execute on function public.grupo_voluntarios() to authenticated;

-- ── Comprobación ───────────────────────────────────────────────
--  select nombre, gestiona_grupo from voluntarios where gestiona_grupo;
--  (marca a la persona desde la ficha del planificador, o aquí:)
--  update voluntarios set gestiona_grupo = true where nombre = 'NOMBRE APELLIDO';
