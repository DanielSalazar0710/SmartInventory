# Exposición · bloque de Jalil Chano

Confianza en el dato, autonomía y conexión con el Deber 3 (diapositivas 6-8 y 15-16).

## Diapositiva 6: por qué medir la confianza

Objetivo: 20 segundos.

“Para decidir cuánto puede hacer el agente, primero necesitamos saber cuánto
podemos confiar en los datos. Evaluamos cinco dimensiones y las convertimos en
trece consultas. Una consulta que devuelve filas encontró un problema. Que no
devuelva filas solo significa que no encontró una infracción en lo que evaluó.”

## Diapositiva 7: cinco dimensiones y sus controles

Objetivo: 1 minuto y 10 segundos.

“Completitud pregunta si falta algo: DQ-07 detecta un pedido cuyo cliente todavía
no está en el mapa. Validez pregunta si el dato cumple una regla: DQ-05 compara
costo y presupuesto, y las paradas con los códigos del pedido. Unicidad evita
asignar el mismo pedido a dos propuestas vigentes con DQ-06. Consistencia compara
fuentes: DQ-08 concilia saldo y movimientos. Actualidad pregunta si la información
sigue vigente: DQ-13 señala compras aprobadas que ya superaron la fecha esperada
más el plazo del proveedor.

Una misma consulta puede cubrir más de una dimensión. Y trece OK no equivalen a
trece garantías: un mapa puede apuntar a un cliente existente y aun así ser el
cliente equivocado. Una tabla vacía también puede hacer que un control pase.”

Precisión sobre la diapositiva: DQ-05 consulta `cost <= budget`; el nombre del
archivo menciona batería, pero esta consulta no compara directamente la batería.

## Diapositiva 8: la brecha de inventario y compras

Objetivo: 1 minuto y 30 segundos.

“Si registramos dos veces una recepción de treinta unidades, el libro y el saldo
suben juntos. DQ-08 pasa porque los dos coinciden; no significa que existan esas
unidades en la bodega. DQ-12 compara el saldo contra el último conteo físico y
detecta la diferencia: en la demo, ciento dos frente a setenta y dos.

El umbral del SQL es la mayor cantidad entre dos unidades y el dos por ciento
del conteo redondeado hacia arriba. Solo falla si se supera. Con setenta y dos
unidades contadas, una diferencia de dos pasa y una de tres falla. La calidad del
conteo sigue siendo importante: hoy no se detectan los SKU sin conteo ni se exige
que sea reciente.

DQ-13 cubre otro stock fantasma: compras aprobadas que no llegaron. El dueño es
compras, con cuarenta y ocho horas para confirmar. En DQ-12, el dueño es bodega,
con veinticuatro horas para recontar y ajustar. La política recomendada es detener
ese SKU para DQ-12 y degradarse y avisar para DQ-13. El agente actual todavía no
aplica esas acciones automáticamente: conectarlo al gate es trabajo pendiente.”

Transición sugerida: “Con estos controles ya podemos comprobar qué error aparece
y cómo se repara. Daniel presenta la demostración.”

## Diapositiva 15: autonomía y Deber 3

Objetivo: 35 segundos.

“Recomendamos nivel uno: una persona aprueba cada propuesta. En la simulación,
pasar al nivel dos añade cuarenta y seis dólares mensuales, deja el cuarenta y tres
por ciento de los viajes sin revisión y sube los fallidos de cero coma treinta y
tres a cero coma cincuenta por ciento. No justifica el riesgo.

Del Deber tres mantenemos nivel uno, la persona que decide y los permisos impuestos
por la base. Cambia la evidencia necesaria: libro y saldo pueden coincidir y estar
mal. Por eso sumamos el conteo físico y exigimos auditoría obligatoria.”

Apoyo para preguntas: cuatro semanas con 13/13 OK, exactitud >=98 %, aceptación
>=95 %, <=2 % de propuestas corregidas y auditoría obligatoria implementada para
considerar subir; volver a nivel uno si un criterio falla dos días consecutivos.
Estas son condiciones propuestas, no cuatro semanas ya observadas.

## Diapositiva 16: cierre

Objetivo: 10 segundos.

“El siguiente paso es medir cuatro semanas con conteo ciego, reemplazar la línea
base simulada y conectar el gate y la auditoría al agente antes de ampliar la
autonomía. Gracias.”

Tiempo total del bloque: 3 minutos y 45 segundos.

## Preguntas del bloque

| Pregunta | Respuesta breve y verificable |
|---|---|
| ¿Qué garantiza un OK? | Que la consulta no encontró filas infractoras; no garantiza verdad comercial, cobertura completa ni una tabla poblada. |
| ¿Por qué DQ-08 no basta? | Una recepción duplicada aumenta saldo y libro a la vez; solo el conteo independiente permite ver esas unidades fantasma. |
| ¿Dos unidades o dos por ciento? | Se usa el mayor umbral y se redondea el porcentaje hacia arriba; la diferencia debe superarlo estrictamente. |
| ¿Qué ocurre si no hay conteo? | DQ-12 excluye ese SKU. Es una brecha; hace falta otro control de cobertura y actualidad del conteo. |
| ¿Cuándo falla DQ-13? | APPROVED, sin recepción y fecha esperada anterior a ahora menos el plazo del SKU. La igualdad no falla. |
| ¿El agente se detiene hoy? | No: el gate detecta, pero el agente no lo consulta antes de proponer. Detenerse/degradarse es la política pendiente de integrar. |
| ¿Qué controles explican DQ-01 y DQ-07? | DQ-01 detecta mapas sin cliente maestro; DQ-07 pedidos sin mapa. No validan que el segmento comercial elegido sea el correcto. |
| ¿Por qué nivel uno? | El beneficio adicional simulado de nivel dos es 46 USD/mes frente a 43 % de viajes sin revisión y más fallidos. |
| ¿La auditoría es obligatoria? | Todavía no. Un error puede dejar EXECUTED en memoria y PENDING_APPROVAL en la base; falta detener la acción si no se registra. |
| ¿Por qué no RLS ahora? | Este modelo tiene un almacén; no se demostró aislamiento entre bodegas. La recomendación previa para varias bodegas sigue siendo un problema distinto. |
| ¿Qué pasa con la privacidad? | lp_reader puede leer el payload completo de auditoría. Proponemos vista sin datos personales y retención de 12 meses; no están implementadas ni verificadas como política operativa. |

## Aportes del bloque al repositorio

- README: los trece controles agrupados por dimensión de calidad, con su límite.
- DQ-12 y DQ-13: comentarios con el umbral estricto, ejemplos de frontera y casos
  que quedan fuera, sin cambiar las consultas.
- `logistpulse/deberes/bases-de-datos/ci/verify_umbrales_dq12_dq13.py`: 17 casos
  contra PostgreSQL con datos sintéticos que se revierten. Resultado en
  [`evidencias/umbrales-dq12-dq13/`](../evidencias/umbrales-dq12-dq13/): 17 PASS y
  13/13 OK antes y después.
