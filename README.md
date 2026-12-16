# Smart Inventory · PostgreSQL

Relational model for a warehouse inventory (lots, locations, stock, movements, orders, FEFO reservations, suppliers and purchase orders) where **the database itself enforces the business rules**, so no application bug can oversell or corrupt the stock.

## Design decisions

| Problem | Decision |
|---|---|
| Stock that drifts from its history | **Hybrid ledger/balance:** `movimiento` is an immutable ledger (source of truth); `existencia_lote` is a balance written only by triggers in the same transaction |
| Someone writing the balance by hand | Single write path + **least-privilege roles** (`si_app` cannot touch the balance) + reconciliation views that must return 0 rows |
| Overselling under concurrency | `READ COMMITTED` + `SELECT … FOR UPDATE` in FEFO order, backed by `CHECK (reserved <= physical)`; chosen over `SERIALIZABLE` after measuring both |
| Slow traceability queries | Indexes kept only when `EXPLAIN (ANALYZE, BUFFERS)` proves the gain; one candidate dropped |

## Results

- **39/39** integrity tests pass (invalid FK, negative quantity, duplicate key, invalid state transition…).
- **Concurrency:** no overselling in any scenario. With 20 clients, `FOR UPDATE` took 1.17 s with 0 retries vs. `SERIALIZABLE` 3.1 s with 190 retries.
- **Indexing:** traceability query 1,274 → 51 pages read (6.5 ms → 0.1 ms) at +16 % write cost, measured on 24k lots / 20k orders.

**Stack:** PostgreSQL 16 · PL/pgSQL (triggers, functions) · window functions · Python (psycopg) · Docker

## Structure

```
sql/          schema, seed, queries, transactions, views and indexes (run in order 01 → 05)
tests/        integrity tests + concurrency experiment (two sessions, scenarios E0–E7)
benchmarks/   volume seed + EXPLAIN before/after indexes
docs/         data model, ER diagram, data dictionary, rule matrix, normalization (up to BCNF)
evidencias/   real output of every script
```

## Run

```bash
docker compose up -d     # PostgreSQL 16 on localhost:55433
PGHOST=localhost PGPORT=55433 PGUSER=si_admin PGPASSWORD=si_local PGDATABASE=smart_inventory \
  scripts/ejecutar_todo.sh            # Windows: .\scripts\ejecutar_todo.ps1

pip install "psycopg[binary]"
python tests/concurrencia/experimento.py   # same PG* variables
```

## Authors

Daniel Salazar · Andretty Ochoa · Jalil Chano
