"""Comprueba los umbrales reales de DQ-12 y DQ-13 en el lakehouse local.

Solo fixtures sintéticos; todas las modificaciones de filas se revierten.
Uso: python deberes/bases-de-datos/ci/verify_umbrales_dq12_dq13.py --out ../evidencias/umbrales-dq12-dq13
Requiere psycopg2-binary y el lakehouse preparado.
"""
import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path

import psycopg2

BD = Path(__file__).resolve().parent.parent


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', type=Path, required=True)
    args = ap.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    conn = psycopg2.connect(host=os.getenv('PGHOST', '127.0.0.1'),
                            port=os.getenv('PGPORT', '5432'), dbname='logistpulse',
                            user='lp', password='lp_secret', connect_timeout=3)
    records = []
    def run(cur, name, setup, query, expected):
        cur.execute('SAVEPOINT caso')
        try:
            setup(cur)
            cur.execute(query)
            observed = bool(cur.fetchall())
            assert observed == expected, (name, observed, expected)
            records.append({'case': name, 'expected_failure': expected,
                            'observed_failure': observed, 'result': 'PASS'})
        finally:
            cur.execute('ROLLBACK TO SAVEPOINT caso')
            cur.execute('RELEASE SAVEPOINT caso')
    try:
        with conn.cursor() as cur:
            def gate():
                state = {}
                for path in sorted((BD/'checks').glob('dq_*.sql')):
                    cur.execute(path.read_text(encoding='utf-8'))
                    state[path.stem] = len(cur.fetchall())
                return state
            initial = gate()
            assert len(initial) == 13 and not any(initial.values()), initial
            # Conserva el SELECT real y filtra solo el SKU del fixture.
            q12 = (BD/'checks/dq_12_inventory_physical_accuracy.sql').read_text(encoding='utf-8')
            q12 = 'SELECT * FROM (' + q12.rstrip().rstrip(';') + ") x WHERE sku_code='SKU-01'"
            for count, difference, expected in [(72,2,False),(72,3,True),(72,-3,True),
                    (1000,20,False),(1000,21,True),(101,3,False),(101,4,True),
                    (0,2,False),(0,3,True)]:
                def setup(c, count=count, difference=difference):
                    c.execute("INSERT INTO inv.cycle_count(sku_code,counted_qty,counted_by,counted_at) VALUES('SKU-01',%s,'fixture-umbral',now()+interval '1 hour')", (count,))
                    c.execute("UPDATE inv.stock_level SET on_hand=%s WHERE sku_code='SKU-01'", (count+difference,))
                run(cur, f'DQ12_conteo_{count}_delta_{difference}', setup, q12, expected)
            run(cur, 'DQ12_sin_conteo_no_detectado',
                lambda c: c.execute("DELETE FROM inv.cycle_count WHERE sku_code='SKU-01'"), q12, False)
            def stale(c):
                c.execute("UPDATE inv.cycle_count SET counted_at=now()-interval '30 days' WHERE sku_code='SKU-01'")
            run(cur, 'DQ12_conteo_antiguo_coincidente_no_detectado', stale, q12, False)
            q13 = (BD/'checks/dq_13_po_overdue_in_transit.sql').read_text(encoding='utf-8')
            q13 = 'SELECT * FROM (' + q13.rstrip().rstrip(';') + ") x WHERE sku_code='SKU-04'"
            for name, seconds, status, received, expected in [
                ('igual_limite',0,'APPROVED',False,False),
                ('un_segundo_despues',1,'APPROVED',False,True),
                ('un_segundo_antes',-1,'APPROVED',False,False),
                ('propuesta_no_aprobada',1,'PROPOSED',False,False),
                ('recepcion_informada',1,'RECEIVED',True,False)]:
                def setup(c, seconds=seconds, status=status, received=received):
                    c.execute("""UPDATE inv.purchase_order p SET status=%s,
                        expected_at=CASE WHEN %s IS NULL THEN NULL ELSE now()-make_interval(days=>s.lead_time_days)-(%s * interval '1 second') END,
                        received_at=CASE WHEN %s THEN now() ELSE NULL END
                        FROM inv.sku s WHERE p.sku_code=s.sku_code AND p.proposed_by='demo-en-camino'""",
                        (status, seconds, seconds, received))
                    assert c.rowcount == 1
                run(cur, 'DQ13_'+name, setup, q13, expected)
            cur.execute('SAVEPOINT fecha_nula')
            try:
                cur.execute("UPDATE inv.purchase_order SET expected_at=NULL WHERE proposed_by='demo-en-camino'")
            except psycopg2.errors.NotNullViolation as exc:
                assert exc.pgcode == '23502'
                records.append({'case':'DQ13_fecha_nula_rechazada_por_esquema',
                                'sqlstate':exc.pgcode,'result':'PASS'})
            else:
                raise AssertionError('expected_at NULL fue aceptada')
            finally:
                cur.execute('ROLLBACK TO SAVEPOINT fecha_nula')
                cur.execute('RELEASE SAVEPOINT fecha_nula')
            final = gate()
            assert final == initial
        conn.rollback()
        result = {'checked_utc':datetime.now(timezone.utc).isoformat(),
                  'cases':records,'passed':len(records),'initial_gate':initial,
                  'final_gate':final,'row_changes':'ROLLBACK','result':'PASS'}
        (args.out/'umbrales.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
        (args.out/'umbrales.txt').write_text('\n'.join(r['case']+': PASS' for r in records)+'\n13/13 OK antes y después. ROLLBACK.\n',encoding='utf-8')
        print(f'{len(records)} casos PASS; 13/13 OK antes y después; ROLLBACK.')
    finally:
        conn.rollback()
        conn.close()


if __name__ == '__main__':
    main()
