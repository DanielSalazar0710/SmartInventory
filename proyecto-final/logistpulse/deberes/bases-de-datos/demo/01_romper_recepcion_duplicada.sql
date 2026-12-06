-- Falla 1 · Stock inflado por una recepción registrada dos veces (escenario D).
-- Alguien registra otra vez la recepción de 30 unidades de Arroz (SKU-01) con otra clave. El libro y el saldo
-- quedan de acuerdo entre sí, así que DQ-08 sigue en OK; en la percha no hay esas 30 unidades.
-- Predicción: DQ-08 OK, DQ-12 FALLA para SKU-01 (saldo 30 unidades por encima del conteo físico).
INSERT INTO inv.stock_movement (sku_code, kind, qty, ref, idempotency_key)
VALUES ('SKU-01', 'RECEIPT', 30, 'PO-duplicada', 'demo-duplicada-' || extract(epoch FROM now())::bigint);
UPDATE inv.stock_level SET on_hand = on_hand + 30, updated_at = now() WHERE sku_code = 'SKU-01';
SELECT sku_code, on_hand AS saldo_sistema, counted_qty AS conteo_fisico, diferencia
FROM mart_ops.v_inventory_accuracy WHERE sku_code = 'SKU-01';
