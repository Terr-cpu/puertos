-- ════════════════════════════════════════════════════════════════════════════
--  20 · Datos de contacto y de servicio de los voluntarios
--
--  Columnas nuevas en voluntarios (las rellena el administrador):
--    · telefono      texto
--    · idiomas       lista de idiomas            p. ej. {Español,Inglés}
--    · congregacion  texto
--    · sirve_de      lista de códigos            A anciano · SM siervo ministerial ·
--                                                PR precursor regular · PA precursor auxiliar ·
--                                                P publicador
--
--  Privacidad: cada voluntario solo ve su propia ficha (14_cerrar_bd.sql) y no puede
--  cambiar estos datos: se añaden al trigger voluntarios_solo_topes.
--  Se puede ejecutar más de una vez.
-- ════════════════════════════════════════════════════════════════════════════

alter table public.voluntarios add column if not exists telefono     text;
alter table public.voluntarios add column if not exists idiomas      text[];
alter table public.voluntarios add column if not exists congregacion text;
alter table public.voluntarios add column if not exists sirve_de     text[];

-- Mismo trigger que 18_formaciones.sql, con las columnas nuevas.
create or replace function public.voluntarios_solo_topes()
returns trigger
language plpgsql
as $$
begin
  if auth.role() is distinct from 'authenticated' or public.es_admin() then
    return new;
  end if;
  if (new.id, new.nombre, new.tiene_llave, new.activo, new.email, new.creado_en, new.gestiona_grupo,
      new.telefono, new.idiomas, new.congregacion, new.sirve_de)
     is distinct from (old.id, old.nombre, old.tiene_llave, old.activo, old.email, old.creado_en, old.gestiona_grupo,
      old.telefono, old.idiomas, old.congregacion, old.sirve_de) then
    raise exception 'Solo puedes cambiar cuántos sábados y domingos puedes hacer';
  end if;
  if new.dispo_habilitada and not coalesce(old.dispo_habilitada, false) then
    raise exception 'Solo el coordinador puede habilitar el cambio de disponibilidad';
  end if;
  return new;
end;
$$;

-- Comprobar:
--  select nombre, telefono, idiomas, congregacion, sirve_de from voluntarios order by nombre;
