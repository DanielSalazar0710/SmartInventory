# Verificación final en el PC de Daniel (6 de diciembre de 2026)

Repetimos la demostración completa sobre una instalación limpia del lakehouse en Windows (Docker Desktop) para confirmar que funciona fuera del entorno donde la preparamos.

| Paso | Resultado |
|---|---|
| Servicios | PostgreSQL 16, MinIO y Grafana arriba; seed, ETL y ML ejecutados (3 869 filas en `dw.fact_shipment`, AUC del modelo 0,694 en esta corrida) |
| Esquema | `db-apply` dos veces sin errores (`db-apply.txt`, `db-apply-repetido.txt`) |
| Pruebas | 14 de 14 (`test-bd.txt`) |
| Gate al inicio y al final | 13 de 13 OK (`db-check-final.txt`, `grafana-final.png`) |
| Recepción duplicada | DQ-08 OK y DQ-12 FALLA (saldo 102, conteo 72); ajuste −30 → 13 OK |
| Saldo editado sin movimiento | DQ-08 y DQ-12 FALLAN; saldo rehecho desde el libro → 13 OK |
| Cliente sin mapear | DQ-07 FALLA; alta en el mapa → 13 OK |
| Compra vencida | DQ-13 FALLA; nueva fecha → 13 OK |
| Privilegios de `lp_agent` | DELETE/UPDATE de auditoría y cambios de inventario rechazados (SQLSTATE 42501); INSERT permitido; el trigger del libro rechaza el DELETE incluso al dueño (P0001) |
| Autoaprobación | Rechazada (42501) sobre una propuesta pendiente creada dentro de la transacción |
| Integración `e2e_pg.py` | OK con el seed mínimo de CI; con el lakehouse completo falla la aserción de Supermaxi (CORPORATE frente a PYME), como explica el riesgo 1 del informe |

La secuencia completa se puede repetir con `logistpulse/deberes/bases-de-datos/ci/verify_demo.py` (`demo.txt`, `demo.json`).

## Límites del agente que confirmamos

`ci/verify_agent_limits.py` (`limites-agente.txt`) reproduce con el actuador en modo de prueba los tres límites que el informe señala:

- Con DQ-12 en falla, el agente sigue creando propuestas: la política de detenerse o degradarse aún no está conectada al agente.
- Con un aprobador no registrado, el agente marca EXECUTED y PostgreSQL conserva PENDING_APPROVAL: la auditoría no es obligatoria.
- El rol `lp_agent` puede escribir el identificador de un aprobador registrado: el registro de aprobadores no autentica a la persona; falta separar el rol de aprobación.

Por eso recomendamos el nivel 1 de autonomía y no damos el sistema por listo para producción.
