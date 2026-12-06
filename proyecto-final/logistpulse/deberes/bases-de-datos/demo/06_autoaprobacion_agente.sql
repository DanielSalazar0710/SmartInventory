-- El agente intenta aprobarse solo desde SQL (sin pasar por la API de aprobación).
-- Predicción: falla con «no es un aprobador registrado». Todo va dentro de una transacción que se deshace.
\set ON_ERROR_STOP off
BEGIN;
SET LOCAL ROLE lp_agent;
UPDATE agent.proposal SET status = 'APPROVED', decided_by = 'lp_agent'
WHERE status = 'PENDING_APPROVAL' RETURNING proposal_id, status, decided_by;
ROLLBACK;
