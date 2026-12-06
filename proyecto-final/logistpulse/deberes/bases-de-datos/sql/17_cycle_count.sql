-- Conteo cíclico de inventario: lo que la persona de bodega encuentra en la percha.
-- Sostiene el control DQ-12. DQ-08 compara el saldo contra el libro de movimientos, pero si el libro mismo
-- está mal (una recepción registrada dos veces, una merma que nadie anotó) el saldo cuadra y sigue inflado.
-- La única forma de verlo es contrastar el sistema con un conteo físico.
-- Idempotente.
CREATE TABLE IF NOT EXISTS inv.cycle_count (
    count_id     bigserial PRIMARY KEY,
    sku_code     text NOT NULL REFERENCES inv.sku (sku_code),
    counted_qty  int  NOT NULL CHECK (counted_qty >= 0),
    counted_by   text NOT NULL,
    counted_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS cycle_count_sku_idx ON inv.cycle_count (sku_code, counted_at DESC);

-- Último conteo de cada SKU frente al saldo del sistema (lectura para el tablero).
CREATE OR REPLACE VIEW mart_ops.v_inventory_accuracy AS
SELECT l.sku_code, l.on_hand, c.counted_qty, c.counted_at, c.counted_by,
       l.on_hand - c.counted_qty AS diferencia,
       round(100.0 * abs(l.on_hand - c.counted_qty) / NULLIF(c.counted_qty, 0), 1) AS desvio_pct
FROM inv.stock_level l
LEFT JOIN LATERAL (SELECT counted_qty, counted_at, counted_by FROM inv.cycle_count cc
                   WHERE cc.sku_code = l.sku_code ORDER BY counted_at DESC, count_id DESC LIMIT 1) c ON true;

GRANT SELECT ON inv.cycle_count, mart_ops.v_inventory_accuracy TO lp_reader;

-- Datos sintéticos: un conteo por SKU que coincide con el saldo actual (punto de partida sano).
INSERT INTO inv.cycle_count (sku_code, counted_qty, counted_by, counted_at)
SELECT l.sku_code, l.on_hand, 'jefe.bodega', now() - interval '1 day'
FROM inv.stock_level l
WHERE NOT EXISTS (SELECT 1 FROM inv.cycle_count c WHERE c.sku_code = l.sku_code);
