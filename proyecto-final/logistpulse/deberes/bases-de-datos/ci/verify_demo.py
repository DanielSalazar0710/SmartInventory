"""Demo técnica reproducible sobre datos sintéticos. Requiere el lakehouse preparado.

Desde logistpulse: python deberes/bases-de-datos/ci/verify_demo.py --out ../evidencias/cierre-2026-12-06
Solo para datos sintéticos; no usar contra datos de producción.
"""
import argparse
import contextlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time
from datetime import datetime, timezone

import psycopg2

ROOT = Path(__file__).resolve().parents[3]
BD = ROOT / 'deberes' / 'bases-de-datos'


def connect(user='lp', password='lp_secret'):
    return psycopg2.connect(host=os.getenv('PGHOST', '127.0.0.1'), connect_timeout=3,
                            port=os.getenv('PGPORT', '5432'),
                            dbname=os.getenv('PGDATABASE', 'logistpulse'),
                            user=user, password=password)


def execute_file(name):
    print(f'\nSQL: demo/{name}', flush=True)
    with contextlib.closing(connect()) as conn, conn:
        with conn.cursor() as cur:
            cur.execute((BD / 'demo' / name).read_text(encoding='utf-8'))
            if cur.description:
                print(cur.fetchall(), flush=True)


def gate(label, expected):
    print(f'\nGATE {label}; predicción: {expected or "13 OK"}', flush=True)
    if os.name == 'nt':
        cmd = ['pwsh', '-NoProfile', '-File', str(ROOT / 'scripts/windows/bd.ps1'), 'check']
    else:
        cmd = ['bash', str(BD / 'scripts/db_check.sh')]
    env = dict(os.environ, PSQL='docker compose exec -T postgres psql -U lp -d logistpulse')
    result = subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, encoding='utf-8', errors='replace')
    print(result.stdout, result.stderr, flush=True)
    if result.returncode != (1 if expected else 0):
        raise AssertionError(f'Código inesperado: {result.returncode}')
    failures = []
    with contextlib.closing(connect()) as conn, conn:
        with conn.cursor() as cur:
            checks = sorted((BD / 'checks').glob('dq_*.sql'))
            assert len(checks) == 13
            for path in checks:
                cur.execute(path.read_text(encoding='utf-8'))
                rows = cur.fetchall()
                if rows:
                    failures.append(path.stem[:5])
                    print(path.stem, rows, flush=True)
    assert failures == expected, (failures, expected)
    return {'label': label, 'failed': failures, 'exit_code': result.returncode}


def denied(sql, expected_state='42501', user='lp_agent', password='lp_agent'):
    with contextlib.closing(connect(user, password)) as conn:
        try:
            with conn.cursor() as cur:
                cur.execute(sql)
        except psycopg2.Error as exc:
            assert exc.pgcode == expected_state, (exc.pgcode, str(exc))
            print(f'RECHAZO esperado {exc.pgcode}: {exc.diag.message_primary}', flush=True)
        else:
            raise AssertionError(f'Operación prohibida aceptada: {sql}')
        finally:
            conn.rollback()


def privileges():
    print('\nPRIVILEGIOS: conexión real lp_agent, cada intento se revierte', flush=True)
    for sql in ('DELETE FROM agent.audit_event', "UPDATE agent.audit_event SET kind='x'",
                "UPDATE agent.proposal SET robot='AMR-99'", 'UPDATE inv.stock_level SET on_hand=9999'):
        denied(sql)
    with contextlib.closing(connect('lp_agent', 'lp_agent')) as conn:
        with conn.cursor() as cur:
            cur.execute("INSERT INTO agent.audit_event(ts,kind,payload) VALUES(now(),'demo_privilegios','{}')")
            assert cur.rowcount == 1
            print('INSERT permitido: 1 fila (sin SELECT ni RETURNING)', flush=True)
        conn.rollback()
    denied("DELETE FROM inv.stock_movement WHERE sku_code='SKU-01'", 'P0001', 'lp', 'lp_secret')
    # La fila pendiente se crea en la misma transacción: evita un falso positivo por UPDATE 0.
    with contextlib.closing(connect()) as conn:
        try:
            with conn.cursor() as cur:
                cur.execute("""INSERT INTO agent.proposal
                    (proposal_id,created_at,robot,order_codes,cost,budget,battery_before,algorithm,exact,source,status)
                    VALUES ('demo-cierre-auto',now(),'AMR-DEMO',ARRAY['CIERRE-01'],1,100,100,'demo',true,'rule','PENDING_APPROVAL')""")
                cur.execute('SET LOCAL ROLE lp_agent')
                try:
                    cur.execute("UPDATE agent.proposal SET status='APPROVED',decided_by='lp_agent' WHERE proposal_id='demo-cierre-auto'")
                except psycopg2.Error as exc:
                    assert exc.pgcode == '42501' and 'aprobador registrado' in str(exc)
                    print('AUTOAPROBACIÓN rechazada con fila pendiente real:', exc.diag.message_primary, flush=True)
                else:
                    raise AssertionError('Autoaprobación aceptada')
        finally:
            conn.rollback()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', type=Path, required=True)
    args = ap.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    summary = {'started_utc': datetime.now(timezone.utc).isoformat(), 'runs': []}
    started = time.monotonic()
    with (args.out / 'demo.txt').open('w', encoding='utf-8') as log, contextlib.redirect_stdout(log):
        print('EJECUCIÓN TÉCNICA AUTOMÁTICA; datos sintéticos; no ensayo oral.', flush=True)
        print(summary['started_utc'], flush=True)
        summary['runs'].append(gate('inicio', []))
        for number, name, expected in (
            ('01', 'recepcion_duplicada', ['dq_12']),
            ('02', 'saldo_sin_movimiento', ['dq_08', 'dq_12']),
            ('03', 'cliente_sin_mapear', ['dq_07']),
            ('04', 'compra_vencida', ['dq_13'])):
            # El caso de cliente necesita volver a quedar sin mapa en cada repetición.
            # Se elimina únicamente el mapa de este fixture, nunca maestros reales.
            if number == '03':
                with contextlib.closing(connect()) as conn, conn:
                    with conn.cursor() as cur:
                        cur.execute("DELETE FROM agent.lab_customer_map WHERE lab_customer='Minimarket La Floresta' AND customer_name='Cliente 003'")
            try:
                execute_file(f'{number}_romper_{name}.sql')
                summary['runs'].append(gate(f'{number}-falla', expected))
            finally:
                execute_file(f'{number}_reparar_{name}.sql')
            summary['runs'].append(gate(f'{number}-reparado', []))
        privileges()
        summary['runs'].append(gate('final', []))
        summary['elapsed_seconds'] = round(time.monotonic() - started, 2)
        summary['status'] = 'PASS'
        print(json.dumps(summary, ensure_ascii=False, indent=2), flush=True)
    (args.out / 'demo.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding='utf-8')
    print(f'Demo PASS: {args.out}; {summary["elapsed_seconds"]} s')


if __name__ == '__main__':
    main()
