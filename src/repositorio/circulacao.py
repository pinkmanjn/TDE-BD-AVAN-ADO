"""Operações transacionais: a atomicidade fica nas procedures SQL."""
from db import abrir_cursor

RELATORIOS = {
    'acervo': 'SELECT * FROM vw_acervo ORDER BY titulo',
    'disponiveis': 'SELECT * FROM vw_exemplares_disponiveis ORDER BY id',
    'abertos': 'SELECT * FROM vw_emprestimos_abertos ORDER BY dias_atraso DESC, emprestimo_id',
    'multas': 'SELECT * FROM vw_multas_leitor ORDER BY multas_apuradas DESC,id',
}

def emprestar(leitor_id, exemplar_id):
    with abrir_cursor(dictionary=False) as cursor:
        retorno = cursor.callproc('sp_emprestar', (leitor_id, exemplar_id, 0))
        return retorno[2]

def devolver(emprestimo_id):
    with abrir_cursor(dictionary=False) as cursor:
        retorno = cursor.callproc('sp_devolver', (emprestimo_id, '0.00'))
        return retorno[1]

def relatorio(nome, limite=30, deslocamento=0):
    with abrir_cursor() as cursor:
        cursor.execute(RELATORIOS[nome] + ' LIMIT %s OFFSET %s', (limite, deslocamento))
        return cursor.fetchall()
