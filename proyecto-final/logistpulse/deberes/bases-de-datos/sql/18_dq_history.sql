-- Historial del Data Trust Gate: cada corrida de db_check.sh deja una fila por control.
-- Sirve para medir la calidad en el tiempo (no solo «hoy está OK») y para el tablero de Grafana.
-- Idempotente.
CREATE TABLE IF NOT EXISTS mart_agent.dq_result (
    run_at        timestamptz NOT NULL,
    control       text NOT NULL,
    failing_rows  int  NOT NULL CHECK (failing_rows >= 0),
    PRIMARY KEY (run_at, control)
);

CREATE OR REPLACE VIEW mart_agent.v_dq_latest AS
SELECT r.control,
       CASE WHEN r.failing_rows = 0 THEN 'OK' ELSE 'FALLA' END AS estado,
       r.failing_rows,
       r.run_at
FROM mart_agent.dq_result r
WHERE r.run_at = (SELECT max(run_at) FROM mart_agent.dq_result);

GRANT SELECT ON mart_agent.dq_result, mart_agent.v_dq_latest TO lp_reader;
