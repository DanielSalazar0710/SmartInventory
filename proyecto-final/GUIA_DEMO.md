# Guía de la demostración en vivo (4 minutos)

Todos los datos son sintéticos. Los controles detectan los errores; el agente actual todavía no consulta el gate para bloquear propuestas (es la política que recomendamos integrar).

Corremos la demo sobre el lakehouse en Docker (PostgreSQL 16 + Grafana). No hace falta levantar el laboratorio Java: para Bases de Datos basta con el lakehouse.

## Antes de la exposición (unos 15 minutos, una sola vez)

Desde la carpeta `logistpulse/` del repositorio, con Docker Desktop abierto.

**Con Git Bash o WSL (usa el Makefile del proyecto):**
```bash
make up-lakehouse        # postgres + minio + grafana
make lakehouse-data      # seed + etl + ml (3 869 despachos en el DW)
make db-apply            # esquema del deber, sql/10..20
docker compose exec -T postgres psql -U lp -d logistpulse < deberes/bases-de-datos/demo/00_datos_demo.sql
make db-check            # deben salir 13 OK
```

**Con PowerShell (sin make ni bash):**
```powershell
.\scripts\windows\bd.ps1 levantar
.\scripts\windows\bd.ps1 datos
.\scripts\windows\bd.ps1 apply
.\scripts\windows\bd.ps1 demo-datos
.\scripts\windows\bd.ps1 check
```

Abrir Grafana en http://localhost:3000 (admin / admin), carpeta **LOGISTPULSE · Bases de Datos**, tablero **Gobierno del dato y KPIs del agente**. Se refresca cada 10 s.

Dejar abiertas dos ventanas: la terminal a la izquierda y Grafana a la derecha.

## Durante la exposición

En cada paso **decimos la predicción antes de ejecutar**.

| # | Decimos | Ejecutamos (Git Bash) | Debe verse |
|---|---|---|---|
| 0 | "Partimos con el gate limpio." | `make db-check` | 13 OK |
| 1 | "Alguien registra dos veces una recepción de 30 unidades de arroz. Predicción: DQ-08 sigue en OK porque libro y saldo suben juntos; DQ-12 falla." | `docker compose exec -T postgres psql -U lp -d logistpulse < deberes/bases-de-datos/demo/01_romper_recepcion_duplicada.sql` y luego `make db-check` | DQ-08 OK · **DQ-12 FALLA** SKU-01 102 vs 72. En Grafana, exactitud baja a 91,7 % y aparece la fila roja. |
| 2 | "El libro es de solo inserción: no borramos el error, lo compensamos con un ajuste." | `… < demo/01_reparar_recepcion_duplicada.sql` y `make db-check` | 13 OK |
| 3 | "Entra un pedido de un cliente que nadie dio de alta. Predicción: DQ-07." | `… < demo/03_romper_cliente_sin_mapear.sql` y `make db-check` | **DQ-07 FALLA** LP-DEMO99 |
| 4 | "Ahora somos el agente e intentamos borrar la auditoría." | `… < demo/05_privilegios_agente.sql` | 4 × `permission denied`, el INSERT sí pasa y el DELETE del libro lo rechaza el trigger |
| 5 | "Y si el agente intenta aprobarse solo…" | `… < demo/06_autoaprobacion_agente.sql` | `"lp_agent" no es un aprobador registrado y activo` |
| — | (Si sobra tiempo) prueba de privilegios del paquete | `make db-apply` (incluye `13_privilege_tests.sql`) | Termina sin error: ningún intento prohibido tuvo éxito |

Con PowerShell, cada `… < archivo.sql` se reemplaza por `.\scripts\windows\bd.ps1 sql deberes\bases-de-datos\demo\<archivo>.sql` y `make db-check` por `.\scripts\windows\bd.ps1 check`.

Al terminar, dejar todo limpio para las preguntas: `03_reparar_cliente_sin_mapear.sql` y `make db-check`.

## Si algo falla en vivo

- Docker no responde: mostrar las capturas del anexo A del informe (son de la misma secuencia).
- Un control sale distinto de lo predicho: decirlo y explicar por qué. La rúbrica premia "no lo sé, lo verificaría así…".
- Para reiniciar los servicios conservando datos: `docker compose stop` y
  `docker compose up -d postgres minio minio-init grafana`. Para recuperar una
  falla de la demo, ejecutar su archivo de reparación y repetir `check`.
  No borrar volúmenes como solución rutinaria: contienen la base y las evidencias.

## Las otras fallas preparadas (para preguntas)

| Archivo | Control que falla |
|---|---|
| `02_romper_saldo_sin_movimiento.sql` | DQ-08 y DQ-12 (saldo editado a mano, sin pasar por el libro) |
| `04_romper_compra_vencida.sql` | DQ-13 (compra aprobada que no llegó) |

Cada una tiene su `*_reparar_*.sql`.

## Repetir la demo con aserciones

Desde `logistpulse/`, con Python y `psycopg2-binary` instalados:

```powershell
python deberes/bases-de-datos/ci/verify_demo.py --out ../evidencias/nueva-ejecucion
```

Comprueba inicio, cuatro fallas aisladas, cada reparación, privilegios con conexión
real `lp_agent`, autoaprobación sobre una fila pendiente real y gate final. Las
pruebas de privilegios se revierten; el caso de recepción conserva ajustes de
compensación. La demo de cliente vuelve a retirar únicamente el mapeo sintético
del fixture para que también funcione al repetirla. Si se interrumpe el proceso,
ejecutar los cuatro archivos de reparación antes de volver a empezar.

`06_autoaprobacion_agente.sql` crea y revierte una propuesta temporal; ya no depende
de que haya propuestas pendientes de una sesión anterior. Los errores mostrados
por 05 y 06 son deliberados y sus scripts permiten continuar; para validación
automática con aserciones usar `verify_demo.py`.

La aceptación de propuestas puede mostrar 0 % o sin datos en una base nueva.
El 50 % que aparece en capturas anteriores corresponde a aquella sesión.
