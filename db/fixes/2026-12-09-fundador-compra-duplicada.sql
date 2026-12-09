-- Fundador: compra del 01/07 duplicada de la deuda inicial (Magnolia Demo) — 2026-12-09
--
-- Pedido de Caro: "el saldo de Fundador me figura más de lo que le debo".
-- Saldo $455.787 = 3 compras pendientes: 01/10 $115.668 + 08/10 $173.502
-- (las que ella ve impagas, $289.170) + 01/07 $166.617, que no se ve en la
-- ficha porque el rango por defecto es de 3 meses.
--
-- La del 01/07 (Café 3 kg) es la misma deuda que la carga manual "deuda
-- pendiente al 2/7/26" ($162.375, pagada el 14/07): se cargó recién el 17/07,
-- sin comprobante y sin percepción (todas las facturas de café de Fundador la
-- tienen). Se borra (con su ítem). No tiene pagos, caja, comprobantes ni stock
-- inicial colgados. El stock de insumos se puso en cero hoy, así que tampoco
-- cambia el stock del café.
--
-- Backup: qa/evidencia-2026-10-13/backup-compra-fundador-0107-2026-12-09.json
-- (en Magnolia-bento). Para deshacerlo: reinsertar la compra y su ítem desde
-- ese JSON.

begin;

do $$
declare
  demo constant uuid := '2eaa43e4-d06d-4568-bcb3-1720587eddac';
  fundador constant uuid := '6c728648-fcd9-4232-98c9-02ff5bc26888';
  compra constant uuid := '6c1d257c-9ec8-42db-90f1-5a374c857434';
  saldo numeric;
  n integer;
begin
  select s.saldo into saldo from public.saldos_proveedores s where s.id = fundador;
  if saldo <> 455787 then raise exception 'Saldo previo inesperado: %', saldo; end if;

  if exists (select 1 from public.pagos_proveedor where compra_id = compra)
     or exists (select 1 from public.comprobante_uploads where compra_id = compra)
     or exists (select 1 from public.insumos where stock_inicial_compra_id = compra) then
    raise exception 'La compra tiene pagos, comprobantes o stock inicial colgados';
  end if;

  delete from public.compra_items where compra_id = compra;
  get diagnostics n = row_count;
  if n <> 1 then raise exception 'Se esperaba 1 ítem, hubo %', n; end if;

  delete from public.compras
   where id = compra and tenant_id = demo and proveedor_id = fundador
     and fecha = '2026-07-01' and total = 166617;
  get diagnostics n = row_count;
  if n <> 1 then raise exception 'No se borró la compra (filas: %)', n; end if;

  select s.saldo into saldo from public.saldos_proveedores s where s.id = fundador;
  if saldo <> 289170 then raise exception 'Saldo final inesperado: %', saldo; end if;
end $$;

commit;
