-- ════════════════════════════════════════════════════════════════════════════
--  23 · Formaciones: quién estaba en el grupo el día de cada formación.
--
--  formaciones.en_grupo = lista de voluntarios que estaban en el grupo ese día.
--  Con ella, «Hermanos y formaciones» distingue al que no asistió (estaba en la
--  lista) del que entró después («Nuevo, pendiente de recibirla»).
--  · Las formaciones nuevas la guardan solas al registrarlas desde la app.
--  · Si está vacía (formaciones antiguas sin lista), la app lo deduce por la fecha
--    de entrada de cada hermano (22_grupo_primer_turno.sql).
--  Se puede ejecutar más de una vez.
-- ════════════════════════════════════════════════════════════════════════════

alter table public.formaciones add column if not exists en_grupo uuid[];

notify pgrst, 'reload schema';
