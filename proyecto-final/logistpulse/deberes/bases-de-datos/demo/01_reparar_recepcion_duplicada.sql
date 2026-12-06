-- Corrección de la falla 1. El libro es de solo inserción: no se borra el movimiento duplicado,
-- se compensa con un ajuste negativo y queda el rastro de quién corrigió y por qué.
INSERT INTO inv.stock_movement (sku_code, kind, qty, ref, idempotency_key)
SELECT 'SKU-01', 'ADJUST', -30, 'Corrige PO-duplicada (conteo cíclico)', 'ajuste-' || m.movement_id
FROM inv.stock_movement m
WHERE m.ref = 'PO-duplicada'
  AND NOT EXISTS (SELECT 1 FROM inv.stock_movement a WHERE a.idempotency_key = 'ajuste-' || m.movement_id);
UPDATE inv.stock_level l SET on_hand = s.total, updated_at = now()
FROM (SELECT sku_code, sum(qty) AS total FROM inv.stock_movement WHERE sku_code = 'SKU-01' GROUP BY sku_code) s
WHERE l.sku_code = s.sku_code;
SELECT sku_code, on_hand AS saldo_sistema, counted_qty AS conteo_fisico, diferencia
FROM mart_ops.v_inventory_accuracy WHERE sku_code = 'SKU-01';
