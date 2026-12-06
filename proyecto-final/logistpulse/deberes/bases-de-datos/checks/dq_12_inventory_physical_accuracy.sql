-- DQ-12 · Exactitud (validez frente a la realidad): el último conteo físico de un SKU difiere del saldo del sistema
-- por encima del MAYOR umbral: 2 unidades o ceil(2 % del conteo). La comparación es estricta (>).
-- Ejemplos: conteo 72 -> tolerancia 2, diferencia 2 pasa y 3 falla;
-- conteo 1000 -> tolerancia 20, diferencia 20 pasa y 21 falla.
-- Detecta el stock inflado que DQ-08 no ve cuando libro y saldo aumentan juntos.
-- Límites: excluye SKU sin conteo; no exige que el conteo sea reciente; no bloquea al agente.
SELECT a.sku_code, a.on_hand AS saldo_sistema, a.counted_qty AS conteo_fisico, a.diferencia, a.desvio_pct
FROM mart_ops.v_inventory_accuracy a
WHERE a.counted_qty IS NOT NULL
  AND abs(a.diferencia) > greatest(2, ceil(0.02 * a.counted_qty));
