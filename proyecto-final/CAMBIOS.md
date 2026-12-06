# Cambios sobre el paquete base

## Bloque de Jalil Chano (6 de diciembre)

- `README.md`: los 13 controles agrupados por dimensión de calidad, con el límite de cada uno.
- `checks/dq_12` y `checks/dq_13`: comentarios con el umbral estricto y ejemplos de frontera; las consultas no cambian.
- `ci/verify_umbrales_dq12_dq13.py`: 17 casos de frontera contra PostgreSQL con datos sintéticos y rollback (17 PASS, 13/13 OK antes y después; `evidencias/umbrales-dq12-dq13/`).
- `notas/Exposicion_Jalil_Chano.md`: guion de las diapositivas 6-8 y 15-16 y preguntas del bloque.

## Ajustes tras la verificación final en Windows (6 de diciembre)

- `scripts/windows/bd.ps1`: se detiene si falla un servicio, propaga los errores de SQL, exige los 13 controles y devuelve código 1 cuando el gate falla.
- `demo/06_autoaprobacion_agente.sql`: crea una propuesta pendiente dentro de la transacción y la revierte. En una base recién preparada no había pendientes, y el `UPDATE 0` no demostraba nada.
- `ci/verify_demo.py`: repite la demo completa con aserciones (predicción, reparación, permisos reales y gate final). `ci/verify_agent_limits.py` reproduce los límites del agente señalados en el informe.
- Evidencia de esa corrida en `evidencias/cierre-2026-12-06/`.

El enunciado aclara que el SQL del paquete solo se había validado en sintaxis (pglast) y nunca contra un PostgreSQL real. Lo ejecutamos el 6 de diciembre de 2026 sobre el lakehouse en Docker (PostgreSQL 16) y estos son los cambios que hicimos. Todos los scripts siguen siendo idempotentes: `make db-apply` se puede repetir.

## Correcciones (fallaban al ejecutar)

| # | Archivo | Qué pasaba | Qué cambiamos |
|---|---|---|---|
| 1 | `base/lakehouse/sql/04_agent.sql`, `99_grants.sql` | PostgreSQL no arrancaba: `role "lp_reader" does not exist`. El GRANT a `lp_reader` estaba antes de crear el rol, porque initdb corre los scripts en orden alfabético. | Los permisos de lectura sobre el esquema `agent` se dan en `99_grants.sql`, después de crear el rol. |
| 2 | `deberes/bases-de-datos/scripts/db_apply.sh`, `db_check.sh` | `make db-apply` fallaba con `sql/10_proposal_stop.sql: No such file or directory`. `psql -f` corre dentro del contenedor y el archivo está en el equipo. | Los scripts envían el SQL por entrada estándar (`< archivo`). Así funciona con psql local y con `docker compose exec -T`. |
| 3 | `db_apply.sh` | `13_privilege_tests.sql` fallaba con `relation "inv.stock_level" does not exist`, porque usa tablas que se crean en 14 y 15. | La prueba de privilegios corre al final, después de todo el esquema. |
| 4 | `sql/16_proposal_stop_sync.sql` (nuevo) | Con el agente funcionando, cada propuesta nueva quedaba sin paradas en `proposal_stop` y DQ-05 la marcaba inválida (5 códigos, 0 paradas). | Un trigger `SECURITY DEFINER` mantiene `proposal_stop` en cada INSERT de `agent.proposal`, sin dar permiso de escritura a `lp_agent`. |
| 5 | `deberes/bases-de-datos/grafana/agent_kpis.json`, `docker-compose.override.yml`, `base/lakehouse/grafana/provisioning/dashboards/bases-de-datos.yml` | El tablero no se cargaba en Grafana y sus paneles apuntaban a un datasource que no existe (`uid: lakehouse`). | Lo rehicimos sobre el datasource `lp-pg` y lo provisionamos en el Grafana del lakehouse (carpeta "LOGISTPULSE · Bases de Datos"). |
| 6 | `docker-compose.override.yml` | `minio/minio` y `minio/mc` ya no se publican en Docker Hub. | Usamos las réplicas `pgsty/minio` y `pgsty/mc`. |

## Riesgos encontrados y mitigados

| # | Archivo | Hallazgo | Mitigación |
|---|---|---|---|
| 7 | `sql/20_approver_registry.sql` (nuevo) | `lp_agent` tiene `UPDATE (status, decided_by)` sobre `agent.proposal`, así que se podía aprobar solo: `UPDATE agent.proposal SET status='APPROVED', decided_by='lp_agent'` funcionaba. | Registro de aprobadores (`agent.approver`) y un trigger que rechaza cualquier decisión firmada por alguien que no esté registrado y activo. Es una mitigación parcial: el arreglo de fondo es un rol `lp_approver` separado. |
| 8 | (sin cambio: código del agente) | Si PostgreSQL rechaza un evento de auditoría, el agente lo registra en su log y ejecuta igual. Un aprobador no registrado quedó EXECUTED en el agente y PENDING en la base. | Lo dejamos como recomendación porque es código de Desarrollo de SW: la auditoría debe ser obligatoria (si no se escribe, no se ejecuta). |

## Lo que añadimos

| Archivo | Para qué |
|---|---|
| `sql/17_cycle_count.sql` | Tabla `inv.cycle_count` (conteo físico) y vista `mart_ops.v_inventory_accuracy` (saldo frente a conteo). |
| `checks/dq_12_inventory_physical_accuracy.sql` | **DQ-12**: el saldo difiere del último conteo físico en más de 2 % o 2 unidades. Detecta el stock inflado que DQ-08 no ve. |
| `checks/dq_13_po_overdue_in_transit.sql` | **DQ-13**: compra aprobada vencida por más del plazo del proveedor que sigue contando como "en camino". |
| `sql/18_dq_history.sql` + cambio en `db_check.sh` | Cada corrida del gate queda guardada en `mart_agent.dq_result`. La vista `mart_agent.v_dq_latest` muestra el último estado. |
| `sql/19_kpi_baseline.sql` | Línea base de los 3 KPIs (despachos fallidos, SLA, horas-persona), marcada como simulación. |
| `demo/` | Un SQL para romper y otro para reparar cada falla de la demostración, más datos para que DQ-09, DQ-10 y DQ-13 evalúen filas reales. |
| `scripts/windows/bd.ps1` | Atajos en PowerShell para quien no tenga `make` ni `bash` en Windows. |

## Cómo comprobarlo

```bash
make up-lakehouse && make lakehouse-data   # o: docker compose up -d postgres minio minio-init grafana
make db-apply                              # 10..20 sin errores (se puede repetir)
make db-check                              # 13 controles en OK
make test-bd                               # 14 pruebas
```

El mismo flujo de `ci-bd` (scripts del lakehouse, `seed_minimal.sql`, `db_apply.sh`, `db_check.sh` y `ci/e2e_pg.py`) lo reprodujimos sobre un PostgreSQL 16 vacío y terminó con `e2e_pg OK`.
