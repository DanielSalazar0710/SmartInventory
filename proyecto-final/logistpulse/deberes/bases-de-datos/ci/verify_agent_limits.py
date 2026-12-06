"""Reproduce límites conocidos con un actuador dry-run; no ejecuta viajes reales.
Requiere psycopg2-binary y PYTHONPATH=base/agent:deberes/bases-de-datos.
Ejecutar después de preparar el lakehouse sintético; produce una propuesta de prueba.
"""
import contextlib
from pathlib import Path
from datetime import datetime, timezone

from lp_db.plugin import PgSink
from lp_db.pg import connect
from lpagent.agent import DispatchAgent
from lpagent.audit import Audit, MemorySink
from lpagent.baseline import FixtureData, BaselineSolver, DryRunActuator

BD = Path(__file__).resolve().parent.parent


def sql(text, params=None):
    with contextlib.closing(connect('lp', 'lp_secret')) as conn, conn:
        with conn.cursor() as cur:
            cur.execute(text, params)
            return cur.fetchall() if cur.description else None


def main():
    print(datetime.now(timezone.utc).isoformat())
    print('LÍMITES CONOCIDOS: observaciones de riesgo, no certificación de seguridad.')
    audit = Audit(MemorySink(), PgSink(lambda: connect('lp_agent', 'lp_agent')))
    agent = DispatchAgent(FixtureData(), BaselineSolver(), DryRunActuator(), audit)
    try:
        sql((BD / 'demo/01_romper_recepcion_duplicada.sql').read_text(encoding='utf-8'))
        assert sql((BD / 'checks/dq_12_inventory_physical_accuracy.sql').read_text(encoding='utf-8'))
        proposal, why = agent.plan()
        assert proposal, why
        print('BRECHA GATE: DQ-12 falla y agent.plan() devuelve propuesta:', proposal.proposal_id)
    finally:
        sql((BD / 'demo/01_reparar_recepcion_duplicada.sql').read_text(encoding='utf-8'))
    try:
        agent.decide(proposal.proposal_id, 'intruso-cierre-no-registrado', True)
        row = sql("SELECT status,decided_by FROM agent.proposal WHERE proposal_id=%s", (proposal.proposal_id,))[0]
        assert proposal.status == 'EXECUTED' and row == ('PENDING_APPROVAL', None)
        print('BRECHA AUDITORÍA: memoria=', proposal.status, '; PostgreSQL=', row, '; actuador=dry-run')
        # La identidad declarada sigue siendo suplantable; todo el intento se revierte.
        with contextlib.closing(connect('lp_agent', 'lp_agent')) as conn:
            with conn.cursor() as cur:
                cur.execute("UPDATE agent.proposal SET status='APPROVED', decided_by='daniel.salazar' WHERE proposal_id=%s RETURNING status", (proposal.proposal_id,))
                assert cur.fetchone() == ('APPROVED',)
                print('BRECHA IDENTIDAD: lp_agent puede declarar un aprobador registrado; ROLLBACK.')
            conn.rollback()
    finally:
        # Cierra solamente el fixture de esta ejecución para evitar duplicados/stale futuros.
        sql("UPDATE agent.proposal SET status='REJECTED',decided_by='ci.bot' WHERE proposal_id=%s", (proposal.proposal_id,))
    print('Límites reproducidos; fixture cerrado como REJECTED por ci.bot; inventario reparado.')


if __name__ == '__main__':
    main()
