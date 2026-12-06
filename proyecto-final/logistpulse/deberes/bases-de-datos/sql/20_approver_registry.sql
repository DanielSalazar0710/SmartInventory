-- Registro de aprobadores autorizados.
-- Al probar los privilegios vimos que lp_agent tiene UPDATE sobre (status, decided_by) de agent.proposal, porque el
-- servicio de aprobación escribe con ese mismo rol. Eso permitía que el agente se aprobara solo desde SQL:
--   UPDATE agent.proposal SET status = 'APPROVED', decided_by = 'lp_agent' ...  -> funcionaba.
-- Este trigger exige que toda decisión la firme una persona registrada y activa. Es una mitigación parcial:
-- el arreglo de fondo es que la aprobación use un rol propio (lp_approver), distinto del rol del agente.
-- Idempotente.
CREATE TABLE IF NOT EXISTS agent.approver (
    approver_id  text PRIMARY KEY,
    full_name    text NOT NULL,
    active       boolean NOT NULL DEFAULT true
);
INSERT INTO agent.approver (approver_id, full_name) VALUES
    ('daniel.salazar', 'Daniel Salazar'),
    ('andretty.ochoa', 'Andretty Ochoa'),
    ('jalil.chano',    'Jalil Chano'),
    ('ci.bot',         'Prueba automática de integración (solo CI)')
ON CONFLICT (approver_id) DO NOTHING;

CREATE OR REPLACE FUNCTION agent.fn_check_approver() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = agent, pg_temp AS $$
BEGIN
  IF NEW.status IN ('APPROVED', 'REJECTED') AND NEW.status IS DISTINCT FROM OLD.status THEN
    IF NOT EXISTS (SELECT 1 FROM agent.approver a WHERE a.approver_id = NEW.decided_by AND a.active) THEN
      RAISE EXCEPTION 'decisión rechazada: "%" no es un aprobador registrado y activo', NEW.decided_by
        USING ERRCODE = 'insufficient_privilege';
    END IF;
  END IF;
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION agent.fn_check_approver() FROM PUBLIC;

DROP TRIGGER IF EXISTS proposal_check_approver ON agent.proposal;
CREATE TRIGGER proposal_check_approver
BEFORE UPDATE ON agent.proposal
FOR EACH ROW EXECUTE FUNCTION agent.fn_check_approver();

GRANT SELECT ON agent.approver TO lp_reader;
