-- Prueba de mínimo privilegio en vivo: nos conectamos como lp_agent e intentamos borrar la auditoría.
-- Predicción: cada intento falla con «permission denied»; el INSERT de auditoría sí funciona.
\set ON_ERROR_STOP off
SET ROLE lp_agent;
SELECT current_user AS conectado_como;
DELETE FROM agent.audit_event;
UPDATE agent.audit_event SET kind = 'borrado';
UPDATE agent.proposal SET robot = 'AMR-99';
UPDATE inv.stock_level SET on_hand = 9999;
INSERT INTO agent.audit_event (ts, kind, payload) VALUES (now(), 'demo_privilegios', '{"nota":"insert permitido"}');
RESET ROLE;
-- Ni siquiera el dueño puede reescribir el libro de inventario: lo impide un trigger.
DELETE FROM inv.stock_movement WHERE sku_code = 'SKU-01';
