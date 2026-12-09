-- Stock en cero: corte movido al arranque del 09/12 (Magnolia Demo) — 2026-12-09
--
-- Sigue a 2026-12-09-stock-insumos-en-cero.sql. Ese script dejó el cero a las
-- 21 h del 09/12 (10/12 00:00 UTC), pensando que Caro arrancaba a contar el
-- 10/12. Arranca a contar HOY: con el corte a las 21 h, sus conteos de hoy
-- quedaban tapados por el cero. Se mueven los 197 ajustes a 09/12 00:00 en
-- Argentina (03:00 UTC):
-- - lo que cuente hoy queda después del cero y vale;
-- - lo que no cuente arranca en 0, suma las compras cargadas desde las 00:00
--   y resta el consumo del 09/12 en adelante.
--
-- Para deshacerlo: borrar los ajustes con la nota de abajo.

begin;

do $$
declare
  demo constant uuid := '2eaa43e4-d06d-4568-bcb3-1720587eddac';
  corte_viejo constant timestamptz := '2026-12-10 00:00:00+00';
  corte constant timestamptz := '2026-12-09 03:00:00+00';  -- 09/12 00:00 en Argentina
  nota_vieja constant text := 'Stock en cero para empezar a controlar desde el 10/12';
  nota constant text := 'Stock en cero para empezar a controlar desde el 09/12';
  n integer;
begin
  update public.insumo_stock_ajustes
     set created_at = corte, notas = nota
   where tenant_id = demo and created_at = corte_viejo and notas = nota_vieja;
  get diagnostics n = row_count;
  if n <> 197 then raise exception 'Se esperaban 197 ajustes para mover, hubo %', n; end if;

  -- Ningún ajuste puede quedar a futuro.
  select count(*) into n from public.insumo_stock_ajustes where tenant_id = demo and created_at > now();
  if n <> 0 then raise exception 'Quedaron % ajustes con fecha a futuro', n; end if;
end $$;

commit;
