-- El agente intenta aprobarse solo desde SQL (sin pasar por la API de aprobación).
-- Predicción: falla con «no es un aprobador registrado». Todo va dentro de una transacción que se deshace.
\set ON_ERROR_STOP off
BEGIN;
-- Fixture transaccional: sin esta fila una base recién preparada devolvía UPDATE 0,
-- que no demuestra que el trigger rechace la autoaprobación.
INSERT INTO agent.proposal
    (proposal_id, created_at, robot, order_codes, cost, budget, battery_before, algorithm, exact, source, status)
VALUES ('demo-autoaprobacion-temporal', now(), 'AMR-DEMO', ARRAY['DEMO-AUTO-01'],
        1, 100, 100, 'demo', true, 'rule', 'PENDING_APPROVAL');
SET LOCAL ROLE lp_agent;
UPDATE agent.proposal SET status = 'APPROVED', decided_by = 'lp_agent'
WHERE proposal_id = 'demo-autoaprobacion-temporal' RETURNING proposal_id, status, decided_by;
ROLLBACK;
