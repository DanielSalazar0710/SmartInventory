-- Falla 2 · Alguien «corrige» el saldo a mano, sin pasar por el libro de movimientos.
-- Predicción: DQ-08 FALLA (saldo 75 vs libro 57) y DQ-12 FALLA (saldo vs conteo físico) para SKU-04.
UPDATE inv.stock_level SET on_hand = on_hand + 18, updated_at = now() WHERE sku_code = 'SKU-04';
