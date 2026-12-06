-- Datos de demostración para que DQ-09, DQ-10 y DQ-13 evalúen filas reales y no tablas vacías.
-- Idempotente: usa claves de idempotencia y comprueba antes de insertar.
-- 1) Una compra recibida de SKU-08 con su movimiento de ingreso y su saldo actualizado.
DO $$
DECLARE v_po bigint;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM inv.purchase_order WHERE proposed_by = 'demo-recibida') THEN
    INSERT INTO inv.purchase_order (sku_code, qty, status, proposed_by, approved_by, created_at, expected_at, received_at)
    VALUES ('SKU-08', 10, 'RECEIVED', 'demo-recibida', 'analista.compras', now() - interval '3 days', now() - interval '1 day', now() - interval '1 day')
    RETURNING po_id INTO v_po;
    INSERT INTO inv.stock_movement (sku_code, kind, qty, ref, idempotency_key)
    VALUES ('SKU-08', 'RECEIPT', 10, 'PO-' || v_po, 'demo-receipt-' || v_po);
    UPDATE inv.stock_level SET on_hand = on_hand + 10, updated_at = now() WHERE sku_code = 'SKU-08';
    INSERT INTO inv.cycle_count (sku_code, counted_qty, counted_by) SELECT 'SKU-08', on_hand, 'jefe.bodega' FROM inv.stock_level WHERE sku_code = 'SKU-08';
  END IF;
END $$;

-- 2) Una compra aprobada y todavía dentro de plazo (en camino, sana).
INSERT INTO inv.purchase_order (sku_code, qty, status, proposed_by, approved_by, expected_at)
SELECT 'SKU-04', 20, 'APPROVED', 'demo-en-camino', 'analista.compras', now() + interval '1 day'
WHERE NOT EXISTS (SELECT 1 FROM inv.purchase_order WHERE proposed_by = 'demo-en-camino');

-- 3) Dos pedidos empacados con cajas coherentes.
INSERT INTO inv.packing_job (order_code, box_capacity, piece_volume, box_count) VALUES
    ('LP-DEMO01', 10, 14, 2), ('LP-DEMO02', 10, 7, 1)
ON CONFLICT (order_code) DO NOTHING;
INSERT INTO inv.packing_box (job_id, box_no, used_volume)
SELECT j.job_id, b.box_no, b.vol
FROM inv.packing_job j
JOIN (VALUES ('LP-DEMO01', 1, 10), ('LP-DEMO01', 2, 4), ('LP-DEMO02', 1, 7)) AS b(order_code, box_no, vol) USING (order_code)
ON CONFLICT (job_id, box_no) DO NOTHING;
