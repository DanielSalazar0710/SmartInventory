-- Corrección de la falla 2: el saldo se reconstruye desde el libro, que es la fuente de verdad.
UPDATE inv.stock_level l SET on_hand = s.total, updated_at = now()
FROM (SELECT sku_code, sum(qty) AS total FROM inv.stock_movement WHERE sku_code = 'SKU-04' GROUP BY sku_code) s
WHERE l.sku_code = s.sku_code;
