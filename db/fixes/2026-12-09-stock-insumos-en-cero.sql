-- Stock de insumos en cero para volver a controlar (Magnolia Demo) — 2026-12-09
--
-- Pedido de Fede: igual que el 14/10 (2026-10-14-stock-insumos-en-cero.sql).
-- Se carga un ajuste a 0 (como un conteo) en cada insumo con control de stock:
-- ingredientes y descartables (197). No se borra nada: el historial de
-- compras, consumos y ajustes (incluidos los conteos de Caro desde el 15/10)
-- queda igual.
--
-- - Hoy (09/12) no había conteos al correrlo; si los hubiera, se respetarían.
-- - El ajuste lleva fecha 10/12 00:00 UTC (09/12 21:00 en Argentina): la vista
--   insumo_stock descuenta el consumo por día en UTC, así que las ventas y la
--   producción del 09/12 no descuentan desde cero. Las compras cargadas antes
--   de esa hora tampoco suman.
-- - Backup del stock previo: qa/evidencia-2026-10-13/backup-stock-insumos-2026-12-09.json
--   (en Magnolia-bento).
--
-- Para deshacerlo: borrar los ajustes con esa fecha y la nota de abajo; vuelve
-- todo a como estaba.

begin;

do $$
declare
  demo constant uuid := '2eaa43e4-d06d-4568-bcb3-1720587eddac';
  corte constant timestamptz := '2026-12-10 00:00:00+00';
  hoy constant timestamptz := '2026-12-09 03:00:00+00';  -- 09/12 00:00 en Argentina
  nota constant text := 'Stock en cero para empezar a controlar desde el 10/12';
  contados integer;
  esperados integer;
  n integer;
begin
  select count(distinct a.insumo_id) into contados
    from public.insumo_stock_ajustes a
   where a.tenant_id = demo and a.created_at >= hoy;
  if contados <> 0 then raise exception 'Aparecieron % conteos de hoy: revisar antes de seguir', contados; end if;

  select count(*) into esperados
    from public.insumos i
   where i.tenant_id = demo and i.track_stock
     and not exists (select 1 from public.insumo_stock_ajustes a where a.insumo_id = i.id and a.created_at >= hoy);
  if esperados <> 197 then raise exception 'Se esperaban 197 insumos para poner en cero, hay %', esperados; end if;

  insert into public.insumo_stock_ajustes (insumo_id, tenant_id, stock_teorico, stock_real, notas, created_at, created_by)
  select i.id, demo, coalesce(s.stock_actual, 0), 0, nota, corte, null
    from public.insumos i
    left join public.insumo_stock s on s.insumo_id = i.id
   where i.tenant_id = demo and i.track_stock
     and not exists (select 1 from public.insumo_stock_ajustes a where a.insumo_id = i.id and a.created_at >= hoy);
  get diagnostics n = row_count;
  if n <> esperados then raise exception 'Se cargaron % ajustes, se esperaban %', n, esperados; end if;

  -- Todos los que se pusieron en cero tienen que dar 0 en la vista.
  select count(*) into n
    from public.insumo_stock s
    join public.insumo_stock_ajustes a on a.insumo_id = s.insumo_id and a.created_at = corte and a.notas = nota
   where s.tenant_id = demo and s.stock_actual <> 0;
  if n <> 0 then raise exception 'Quedaron % insumos con stock distinto de cero', n; end if;
end $$;

commit;
