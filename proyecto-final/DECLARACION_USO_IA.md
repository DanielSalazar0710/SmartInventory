# Declaración de uso de inteligencia artificial

**Proyecto:** LOGISTPULSE — Proyecto final de Bases de Datos  
**Integrantes:** Daniel Salazar, Andretty Ochoa y Jalil Chano  
**Fecha:** 6 de diciembre de 2026

Esta declaración distingue la asistencia de IA, las comprobaciones automáticas registradas y la revisión de los integrantes. Las ejecuciones realizadas mediante una herramienta no se presentan como verificaciones manuales personales.

## Herramientas usadas por el grupo

**Usamos** Claude (Anthropic) como asistente principal del proyecto para ejecutar el paquete contra PostgreSQL 16, diagnosticar y corregir las fallas del paquete base, escribir los scripts SQL nuevos (16 a 20), los controles DQ-12 y DQ-13, los scripts de la demostración y el tablero de Grafana, y para redactar el informe, la reflexión sobre el Deber 3, la guía de la demostración y las diapositivas. También lo usamos para integrar en el repositorio los aportes de cada integrante.

**Usamos** ChatGPT y Codex (OpenAI) en los bloques individuales, como se detalla abajo.

## 1. Daniel Salazar — Demostración, repositorio y entrega

**Usamos** Claude, ChatGPT y Codex para preparar y ejecutar la demostración técnica, revisar scripts SQL y de PowerShell, corregir la propagación de errores, preparar pruebas reproducibles, documentar resultados y organizar los entregables. La asistencia incluyó la comprobación de privilegios, el rechazo de autoaprobación y la identificación de diferencias entre el estado del agente y el registrado en PostgreSQL.

**Verificamos** el comportamiento del entorno mediante ejecuciones asistidas sobre PostgreSQL 16 en el computador de Daniel: aplicación repetida del esquema, carga de datos sintéticos, demostración de fallas y reparaciones, 14 pruebas de Bases de Datos y 13 controles en estado OK al inicio y al final de la secuencia válida. Daniel inspeccionó el tablero de Grafana y comprobó la integridad del paquete de entrega.

**Responsabilidad individual:** Daniel explica y defiende la demostración, los permisos, los cambios técnicos y las limitaciones documentadas.

## 2. Andretty Ochoa — Modelo de datos y análisis del escenario D

**Usamos** Claude para preparar la normalización de las paradas (`agent.proposal_stop` y su trigger de sincronización) y el análisis del escenario D, y ChatGPT para apoyar la organización y redacción de este bloque de la declaración. El aporte de Andretty en el repositorio es el commit «Decisiones del modelo: 1FN y referencia a clientes», que documenta en el README la normalización y la decisión de no usar clave foránea hacia `master.customer`.

**Verificamos** en el historial que ese commit está registrado desde su cuenta, y que la tabla `proposal_stop`, su clave compuesta, su relación con `agent.proposal`, el trigger y los controles DQ-01, DQ-04 y DQ-07 que compensan la falta de clave foránea están en los scripts entregados.

**Responsabilidad individual:** Andretty explica y defiende las decisiones del modelo, el alcance de las claves y controles, las alternativas del escenario D y la sensibilidad de los supuestos.

## 3. Jalil Chano — Confianza en el dato, autonomía y conexión con el Deber 3

**Usamos** ChatGPT y Codex para preparar el material del bloque de Jalil: notas para las diapositivas 6–8 y 15–16, preguntas y respuestas, la tabla de controles por dimensión de calidad, las precisiones en los comentarios de DQ-12 y DQ-13 y un script para comprobar los umbrales reales de esos controles. Usamos Claude para revisar ese material e integrarlo al repositorio; el commit se subió desde la cuenta de Daniel con el detalle del aporte de Jalil.

**Verificamos** mediante ejecuciones asistidas contra PostgreSQL 17 casos de frontera de DQ-12 y DQ-13, con reversión de las modificaciones, además de las 14 pruebas de Bases de Datos y el gate final con 13 controles en OK. Se comprobó que DQ-12 usa el mayor umbral entre dos unidades y el 2 % redondeado hacia arriba, que la igualdad del umbral no falla y que el esquema rechaza una fecha esperada nula. También se comprobó que `lp_reader` puede leer el payload de auditoría y se reprodujeron las cifras de autonomía del escenario normal.

**Responsabilidad individual:** Jalil explica y defiende las dimensiones de calidad, los controles, sus umbrales y límites, la recomendación de autonomía y la conexión con el Deber 3.

## En conjunto

**No verificamos** como grupo el sistema en producción ni con datos reales de una empresa: los ahorros, la sensibilidad y las cifras de autonomía son de simulación, y quedan pendientes el bloqueo automático del agente por el gate, la auditoría obligatoria y la clasificación de Supermaxi en el maestro completo.

Cada integrante puede explicar y defender lo entregado.

— Daniel Salazar, Andretty Ochoa, Jalil Chano
