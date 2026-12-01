"""Mede as consultas 01–03 com dados reais do MySQL, sem inventar resultados."""
import argparse
import getpass
import json
import os
import statistics
import time
from pathlib import Path
import mysql.connector
from dotenv import load_dotenv

RAIZ = Path(__file__).resolve().parents[1]
load_dotenv(RAIZ / '.env')
CONSULTAS = [
    ('01', 'SELECT id,exemplar_id,leitor_id,data_emprestimo FROM emprestimo WHERE data_emprestimo BETWEEN CURRENT_DATE - INTERVAL 400 DAY AND CURRENT_DATE - INTERVAL 394 DAY', 'ix_emp_saida'),
    ('02', 'SELECT id,exemplar_id,leitor_id,valor_multa FROM emprestimo WHERE data_devolucao BETWEEN CURRENT_DATE - INTERVAL 397 DAY AND CURRENT_DATE - INTERVAL 391 DAY', 'ix_emp_retorno'),
    ('03', 'SELECT id,leitor_id,exemplar_id,data_prevista FROM emprestimo WHERE data_devolucao IS NULL AND data_prevista < CURRENT_DATE', 'ix_emp_aberto_prazo'),
]

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('fase', choices=['antes','depois'])
    args = parser.parse_args()
    pasta = RAIZ / 'docs' / 'evidencias'
    pasta.mkdir(exist_ok=True)
    conexao = mysql.connector.connect(host=os.getenv('DB_HOST','localhost'), port=int(os.getenv('DB_PORT','3306')), database='biblioteca_digital', user='biblioteca_admin', password=getpass.getpass('Senha do administrador do projeto: '), autocommit=True)
    try:
        cursor = conexao.cursor(dictionary=True)
        try:
            cursor.execute('SHOW INDEX FROM emprestimo')
            indices = {r['Key_name'] for r in cursor.fetchall()}
            esperados = {q[2] for q in CONSULTAS}
            if args.fase == 'antes' and indices & esperados:
                raise SystemExit('Índices já existentes: use uma instalação nova para a linha de base.')
            if args.fase == 'depois' and not esperados <= indices:
                raise SystemExit('Execute 08_indices.sql antes da fase depois.')
            cursor.execute('SELECT VERSION() AS versao, CURRENT_DATE AS dia, COUNT(*) AS linhas FROM emprestimo')
            meta = cursor.fetchone()
            resultado = {'meta': meta, 'consultas': []}
            for numero, sql, indice in CONSULTAS:
                cursor.execute('EXPLAIN ' + sql)
                plano = cursor.fetchall()
                cursor.execute(sql); cursor.fetchall()  # aquecimento
                tempos = []
                for _ in range(7):
                    inicio = time.perf_counter()
                    cursor.execute(sql); registros = cursor.fetchall()
                    tempos.append((time.perf_counter()-inicio)*1000)
                cursor.execute('EXPLAIN ANALYZE ' + sql)
                plano_real = cursor.fetchall()
                resultado['consultas'].append({'consulta': numero,'indice_proposto': indice,'plano': plano,'plano_real': plano_real,'mediana_ms': round(statistics.median(tempos),3),'retornadas':len(registros)})
            (pasta / f'explain_{args.fase}.json').write_text(json.dumps(resultado, default=str, ensure_ascii=False, indent=2), encoding='utf-8')
            print(f'Evidência {args.fase} salva em {pasta}.')
        finally:
            cursor.close()
    finally:
        conexao.close()
    antes, depois = pasta/'explain_antes.json', pasta/'explain_depois.json'
    if antes.exists() and depois.exists():
        a, d = (json.loads(p.read_text(encoding='utf-8')) for p in (antes,depois))
        linhas = ['# Comparativo de otimização — execução real','',f"MySQL: {a['meta']['versao']} → {d['meta']['versao']}; linhas: {a['meta']['linhas']} → {d['meta']['linhas']}; datas: {a['meta']['dia']} → {d['meta']['dia']}.",'','| Consulta | Acesso antes | Acesso depois | Índice depois | Linhas estimadas antes | Linhas estimadas depois | Linhas retornadas A/D | Mediana antes (ms) | Mediana depois (ms) |','|---|---|---|---|---:|---:|---|---:|---:|']
        for x,y in zip(a['consultas'],d['consultas']):
            p,q=x['plano'][0],y['plano'][0]
            linhas.append(f"| {x['consulta']} | {p['type']} | {q['type']} | {q['key']} | {p['rows']} | {q['rows']} | {x['retornadas']}/{y['retornadas']} | {x['mediana_ms']} | {y['mediana_ms']} |")
        linhas += ['', 'Linhas do EXPLAIN são estimativas; os planos EXPLAIN ANALYZE nos JSON incluem linhas e tempos reais dos operadores. A mediana mede execução mais transferência e leitura de resultados pelo driver, não apenas tempo interno do servidor.', 'Compare no mesmo dia, sem alterações de dados. Se o otimizador não escolher o índice ou o tempo não melhorar, registre e explique o resultado em vez de forçar uma conclusão.']
        if a['meta'] != d['meta'] or any(x['retornadas'] != y['retornadas'] for x,y in zip(a['consultas'],d['consultas'])):
            linhas += ['', '**Atenção:** metadados ou quantidade retornada divergem; repita em condições equivalentes.']
        (pasta/'comparativo.md').write_text('\n'.join(linhas)+'\n',encoding='utf-8')
        print('Comparativo gerado.')

if __name__ == '__main__':
    main()
