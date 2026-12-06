-- Falla 4 · Una compra aprobada nunca llegó, pero el sistema la sigue contando como «en camino».
-- Predicción: DQ-13 FALLA para la orden de SKU-04.
UPDATE inv.purchase_order SET expected_at = now() - interval '5 days', created_at = now() - interval '8 days'
WHERE proposed_by = 'demo-en-camino';
