-- DQ-12 · Exactitud (validez frente a la realidad): el último conteo físico de un SKU difiere del saldo del sistema
-- en más del 2 % o en más de 2 unidades. Es el control que detecta el stock inflado que DQ-08 no puede ver,
-- porque DQ-08 solo compara el saldo contra el libro.
SELECT a.sku_code, a.on_hand AS saldo_sistema, a.counted_qty AS conteo_fisico, a.diferencia, a.desvio_pct
FROM mart_ops.v_inventory_accuracy a
WHERE a.counted_qty IS NOT NULL
  AND abs(a.diferencia) > greatest(2, ceil(0.02 * a.counted_qty));
