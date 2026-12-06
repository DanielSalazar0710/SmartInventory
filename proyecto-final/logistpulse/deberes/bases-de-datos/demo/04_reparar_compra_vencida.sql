-- Corrección de la falla 4: compras confirma con el proveedor una nueva fecha.
UPDATE inv.purchase_order SET expected_at = now() + interval '1 day'
WHERE proposed_by = 'demo-en-camino';
