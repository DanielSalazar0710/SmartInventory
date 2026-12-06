#!/usr/bin/env bash
# Ejecuta cada checks/dq_*.sql. Una consulta que devuelve filas = control FALLIDO. Sale con 1 si alguno falla.
# Además guarda el resultado de cada control en mart_agent.dq_result (historial para el tablero), si la tabla existe.
# Uso: scripts/db_check.sh            (usa PSQL, por defecto psql contra localhost con el rol lp)
#      PSQL="docker compose exec -T postgres psql -U lp -d logistpulse" scripts/db_check.sh
set -uo pipefail
cd "$(dirname "$0")/.."
PSQL="${PSQL:-psql -h localhost -U lp -d logistpulse}"
fail=0
run_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)
values=""
for f in checks/dq_*.sql; do
  name=$(basename "$f" .sql)
  out=$($PSQL -v ON_ERROR_STOP=1 -tA < "$f" 2>&1) || { echo "ERROR  $f"; echo "$out"; fail=1; continue; }
  if [ -n "$out" ]; then
    n=$(printf '%s\n' "$out" | wc -l)
    echo "FALLA  $f"; echo "$out" | head -5 | sed 's/^/         /'; fail=1
  else
    n=0; echo "OK     $f"
  fi
  values="${values}${values:+,}('${run_at}','${name}',${n})"
done
if [ -n "$values" ]; then
  echo "DO \$\$ BEGIN IF to_regclass('mart_agent.dq_result') IS NOT NULL THEN INSERT INTO mart_agent.dq_result VALUES ${values} ON CONFLICT DO NOTHING; END IF; END \$\$;" \
    | $PSQL -q >/dev/null 2>&1 || true
fi
exit $fail
