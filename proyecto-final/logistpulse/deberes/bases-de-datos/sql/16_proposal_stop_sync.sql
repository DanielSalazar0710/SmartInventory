-- Sincronización de agent.proposal_stop.
-- Al correr el agente vimos que 10_proposal_stop.sql solo rellena las paradas de las propuestas que ya existían:
-- cada propuesta nueva quedaba sin filas en proposal_stop y DQ-05 la marcaba como inválida (5 códigos, 0 paradas).
-- Este trigger mantiene la tabla normalizada al día en cada INSERT, sin dar a lp_agent permiso de escritura sobre ella.
-- Idempotente: se puede reaplicar.
CREATE OR REPLACE FUNCTION agent.fn_proposal_stop_sync() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = agent, pg_temp AS $$
BEGIN
  INSERT INTO agent.proposal_stop (proposal_id, stop_seq, order_code)
  SELECT NEW.proposal_id, u.ord::int, u.code
  FROM unnest(NEW.order_codes) WITH ORDINALITY AS u(code, ord)
  ON CONFLICT (proposal_id, stop_seq) DO NOTHING;
  RETURN NEW;
END $$;

REVOKE ALL ON FUNCTION agent.fn_proposal_stop_sync() FROM PUBLIC;

DROP TRIGGER IF EXISTS proposal_stop_sync ON agent.proposal;
CREATE TRIGGER proposal_stop_sync
AFTER INSERT ON agent.proposal
FOR EACH ROW EXECUTE FUNCTION agent.fn_proposal_stop_sync();

-- Paradas de propuestas creadas antes de instalar el trigger.
INSERT INTO agent.proposal_stop (proposal_id, stop_seq, order_code)
SELECT p.proposal_id, u.ord::int, u.code
FROM agent.proposal p, unnest(p.order_codes) WITH ORDINALITY AS u(code, ord)
ON CONFLICT (proposal_id, stop_seq) DO NOTHING;
