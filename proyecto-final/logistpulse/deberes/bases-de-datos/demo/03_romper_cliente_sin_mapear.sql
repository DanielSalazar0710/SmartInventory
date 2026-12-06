-- Falla 3 · Entra un pedido de un cliente nuevo que nadie dio de alta en el mapa de datos maestros (escenario A).
-- Predicción: DQ-07 FALLA. El agente le asignaría prioridad 1.0 (la más baja) sin avisar a nadie.
INSERT INTO ods.lab_order (code, lab_id, customer, dest_x, dest_y, status, created_at)
VALUES ('LP-DEMO99', 99, 'Minimarket La Floresta', 4, 9, 'CREATED', now())
ON CONFLICT (code) DO NOTHING;
