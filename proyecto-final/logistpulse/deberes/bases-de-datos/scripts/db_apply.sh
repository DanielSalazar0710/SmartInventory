#!/usr/bin/env bash
# Aplica en orden los scripts de sql/ (tus entregables). Deben ser idempotentes (IF NOT EXISTS / CREATE OR REPLACE).
set -euo pipefail
cd "$(dirname "$0")/.."
PSQL="${PSQL:-psql -h localhost -U lp -d logistpulse}"
shopt -s nullglob
# Primero el esquema y los datos; al final las pruebas de privilegios (13), que tocan
# también las tablas de inventario creadas en 14 y 15.
for f in sql/[0-9]*.sql; do
  [[ "$f" == *privilege_tests* ]] && continue
  echo ">> $f"
  $PSQL -v ON_ERROR_STOP=1 -q < "$f"
done
for f in sql/*privilege_tests*.sql; do
  echo ">> $f"
  $PSQL -v ON_ERROR_STOP=1 -q < "$f"
done
