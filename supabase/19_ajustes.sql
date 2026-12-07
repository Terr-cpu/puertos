-- ══════════════════════════════════════════════════════════════
--  19 · Ajustes generales (clave → valor)
--  ────────────────────────────────────────────────────────────
--  Tabla pequeña para ajustes que no son de un día concreto. La primera clave es
--  «lugares»: los lugares de los turnos (nombre, indicaciones y punto en el mapa)
--  que el administrador define en el planificador (Configurar calendario) y que
--  los voluntarios ven en el cuadrante con «Cómo llegar».
--  (No se guardan en «calendario»: al guardar el calendario se rehacen todas sus filas.)
--
--  · El administrador lo lee y lo cambia todo.
--  · Los voluntarios solo lo leen.
--
--  Cómo ejecutarlo: Supabase → SQL Editor → pegar todo → Run. Se puede repetir.
-- ══════════════════════════════════════════════════════════════

create table if not exists public.ajustes (
  clave       text primary key,
  valor       jsonb not null default '{}'::jsonb,
  actualizado timestamptz not null default now()
);

alter table public.ajustes enable row level security;

drop policy if exists admin_todo on public.ajustes;
create policy admin_todo on public.ajustes for all to authenticated
  using (public.es_admin()) with check (public.es_admin());

drop policy if exists vol_ver on public.ajustes;
create policy vol_ver on public.ajustes for select to authenticated
  using (public.mi_voluntario_id() is not null);

revoke all on public.ajustes from anon;
grant select, insert, update, delete on public.ajustes to authenticated;
