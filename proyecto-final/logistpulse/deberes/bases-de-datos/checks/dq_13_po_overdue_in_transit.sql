-- DQ-13 · Actualidad (reposición): una orden de compra APROBADA cuya fecha esperada ya pasó por más del plazo
-- del proveedor y sigue sin recibirse. El punto de pedido la cuenta como «en camino», así que el stock proyectado
-- queda inflado y no se vuelve a pedir: es stock fantasma.
-- Umbral estricto: expected_at < now() - lead_time_days. Si coincide exactamente, no falla.
-- Ejemplo con plazo 2 días: vencida exactamente 2 días pasa; 2 días y 1 segundo falla.
-- Solo evalúa APPROVED con received_at nulo. El esquema exige expected_at NOT NULL.
-- El SELECT detecta la fila; no modifica v_stock_coverage ni descuenta on_order automáticamente.
SELECT p.po_id, p.sku_code, p.qty, p.expected_at, s.lead_time_days
FROM inv.purchase_order p
JOIN inv.sku s USING (sku_code)
WHERE p.status = 'APPROVED'
  AND p.received_at IS NULL
  AND p.expected_at < now() - make_interval(days => s.lead_time_days);
