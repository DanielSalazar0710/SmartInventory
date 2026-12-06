# Proyecto final de Bases de Datos · LOGISTPULSE

**El dato confiable antes que el agente.** Gobierno del dato a lo largo de la cadena inventario → pedidos → reposición → packing → delivery.

Universidad San Francisco de Quito · Bases de Datos · 6 de diciembre de 2026
**Equipo:** Daniel Salazar, Andretty Ochoa, Jalil Chano
**Escenario elegido:** D · Cadena: un stock inflado hace que el 12 % de los pedidos no salga completo.

## Entregables

**Verificación final en el PC de Daniel:** [evidencias/cierre-2026-12-06](evidencias/cierre-2026-12-06/).

| Entregable | Archivo |
|---|---|
| Informe de análisis estratégico (4 págs + reflexión sobre el Deber 3 + anexos de evidencia) | [`entregables/Informe_ProyectoFinal_LogistPulse.pdf`](entregables/Informe_ProyectoFinal_LogistPulse.pdf) |
| Diapositivas de la exposición (12 min, con notas de quién habla) | [`entregables/Presentacion_ProyectoFinal_LogistPulse.pptx`](entregables/Presentacion_ProyectoFinal_LogistPulse.pptx) |
| Declaración de uso de IA | [`DECLARACION_USO_IA.md`](DECLARACION_USO_IA.md) |
| Guía de la demostración en vivo | [`GUIA_DEMO.md`](GUIA_DEMO.md) |
| Cambios sobre el paquete base | [`CAMBIOS.md`](CAMBIOS.md) |
| Evidencias (salidas de terminal y capturas de Grafana) | [`evidencias/`](evidencias/) |
| Sistema con nuestros cambios | [`logistpulse/`](logistpulse/) |

## Decisión en una línea

Añadimos **DQ-12** (saldo del sistema contra conteo físico) y **DQ-13** (compra vencida que sigue contando como stock en camino) al Data Trust Gate. La política propuesta es detenerse para ese SKU cuando falla DQ-12 y degradarse y avisar cuando falla DQ-13. **El agente actual no consulta el gate ni aplica esas acciones automáticamente**: falta integrar esa política. Mantenemos el **nivel 1 de autonomía** como recomendación, coherente con el Deber 3.

## Resultados principales

- `make db-check`: **13 de 13 controles en OK** (los 11 del paquete más los 2 nuevos).
- En la demo, una recepción duplicada dejó DQ-08 en OK y solo **DQ-12** la detectó (saldo 102 frente a conteo 72).
- El rol del agente no puede borrar ni modificar la auditoría. Se rechaza `decided_by='lp_agent'`, pero puede suplantar el identificador de un aprobador registrado; la separación de roles sigue pendiente.
- Sensibilidad: el 12 % de falta de producto baja a 4 % si el comprador manual no tiene sesgo, y el ahorro de la reposición cae de +214 a +10 USD/mes. Todas las cifras de ahorro son de simulación.
- Encontramos y corregimos 6 fallas del paquete base al ejecutarlo contra PostgreSQL real (ver `CAMBIOS.md`).

## Cómo reproducirlo

```bash
cd logistpulse
make up-lakehouse && make lakehouse-data
make db-apply && make db-check     # 13 OK
make test-bd                       # 14 pruebas
make cadena && make autonomia      # cifras del laboratorio de decisión
```

En Windows sin `make`: `.\scripts\windows\bd.ps1` (ver `GUIA_DEMO.md`).

La verificación completa de fallas y reparaciones está en
`logistpulse/deberes/bases-de-datos/ci/verify_demo.py`; requiere Python con
`psycopg2-binary` y el lakehouse sintético preparado. Los códigos de salida del
atajo PowerShell son ahora `0` para gate sano y `1` para fallas.

El flujo `ci-bd` del paquete está dentro de `logistpulse/.github/` y GitHub no lo ejecuta desde ahí. Por eso añadimos en la raíz del repositorio `.github/workflows/ci-proyecto-final-bd.yml`, que hace lo mismo (esquema, Data Trust Gate e integración con el agente contra PostgreSQL 16) y corre en cada push a esta carpeta.

## Estructura

```
proyecto-final/
├─ entregables/        informe PDF y diapositivas
├─ evidencias/         salidas de terminal (db-apply, db-check, demo, cadena, autonomía, sensibilidad) y capturas
├─ logistpulse/        paquete del proyecto con nuestros cambios
│  └─ deberes/bases-de-datos/
│     ├─ sql/          10..20 (16, 17, 18, 19 y 20 son nuevos)
│     ├─ checks/       dq_01..dq_13 (12 y 13 son nuevos)
│     ├─ demo/         romper y reparar cada falla de la demostración
│     └─ grafana/      tablero de gobierno del dato
├─ CAMBIOS.md · GUIA_DEMO.md · DECLARACION_USO_IA.md
```
