-- Línea base de los 3 KPIs de valor (despachos fallidos, SLA a tiempo, horas-persona) contra la que se compara el agente.
-- Fuente: laboratorio de decisión (make autonomia y make cadena, escenario «normal», 20 días, semilla 1).
-- Son cifras de SIMULACIÓN con supuestos (base/decision_lab/decision_lab/assumptions.json), no datos de la empresa.
-- Cuando existan datos reales, esta tabla se reemplaza por la medición de las primeras 4 semanas en modo manual.
-- Idempotente.
CREATE TABLE IF NOT EXISTS mart_agent.kpi_baseline (
    fuente              text NOT NULL,
    caso                text NOT NULL,
    despachos_fallidos  numeric(5,2) NOT NULL,
    sla_a_tiempo        numeric(5,2) NOT NULL,
    horas_persona_dia   numeric(5,2) NOT NULL,
    costo_dia_usd       numeric(8,2) NOT NULL,
    es_simulacion       boolean NOT NULL DEFAULT true,
    PRIMARY KEY (fuente, caso)
);

INSERT INTO mart_agent.kpi_baseline (fuente, caso, despachos_fallidos, sla_a_tiempo, horas_persona_dia, costo_dia_usd) VALUES
    ('make autonomia', '1. Línea base: despacho manual (FIFO)',  19.17, 98.2, 2.00,  77),
    ('make autonomia', '2. Agente nivel 1 (se aprueba todo)',     0.33, 99.7, 1.13,  30),
    ('make autonomia', '3. Agente nivel 2 (solo riesgosos)',      0.50, 99.7, 0.84,  28),
    ('make cadena',    '1. Cadena todo manual',                  31.0,  84.8, 5.0,  166),
    ('make cadena',    '2. + reposición con punto de pedido',    25.2,  96.0, 5.7,  156),
    ('make cadena',    '3. + packing optimizado',                24.7,  96.3, 3.8,  145),
    ('make cadena',    '4. + despacho optimizado',                1.7,  99.7, 2.3,   83)
ON CONFLICT (fuente, caso) DO NOTHING;

GRANT SELECT ON mart_agent.kpi_baseline TO lp_reader;
