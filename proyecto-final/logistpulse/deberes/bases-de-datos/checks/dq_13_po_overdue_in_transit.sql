-- DQ-13 · Actualidad (reposición): una orden de compra APROBADA cuya fecha esperada ya pasó por más del plazo
-- del proveedor y sigue sin recibirse. El punto de pedido la cuenta como «en camino», así que el stock proyectado
-- queda inflado y no se vuelve a pedir: es stock fantasma.
SELECT p.po_id, p.sku_code, p.qty, p.expected_at, s.lead_time_days
FROM inv.purchase_order p
JOIN inv.sku s USING (sku_code)
WHERE p.status = 'APPROVED'
  AND p.received_at IS NULL
  AND p.expected_at < now() - make_interval(days => s.lead_time_days);
