-- Corrección de la falla 3: el dueño del dato maestro conforma el cliente nuevo con uno existente.
INSERT INTO agent.lab_customer_map (lab_customer, customer_name)
VALUES ('Minimarket La Floresta', 'Cliente 003')
ON CONFLICT (lab_customer) DO NOTHING;
