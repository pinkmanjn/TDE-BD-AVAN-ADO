"""CRUD parametrizado: leitura direta e escritas exclusivamente via procedures."""
from db import abrir_cursor

ENTIDADES = {
    'categoria': ('SELECT id,nome FROM categoria ORDER BY id', 'sp_gerir_categoria', ('nome',)),
    'autor': ('SELECT id,nome,pais FROM autor ORDER BY id', 'sp_gerir_autor', ('nome','pais')),
    'leitor': ('SELECT id,nome,email,cidade,ativo FROM leitor ORDER BY id', 'sp_gerir_leitor', ('nome','email','cidade','ativo')),
}

def listar(entidade, limite=30, deslocamento=0):
    consulta, _, _ = ENTIDADES[entidade]
    with abrir_cursor() as cursor:
        cursor.execute(consulta + ' LIMIT %s OFFSET %s', (limite, deslocamento))
        return cursor.fetchall()

def consultar(entidade, registro_id):
    consulta, _, _ = ENTIDADES[entidade]
    consulta = consulta.replace(' ORDER BY id', ' WHERE id=%s')
    with abrir_cursor() as cursor:
        cursor.execute(consulta, (registro_id,))
        return cursor.fetchone()

def salvar(entidade, acao, registro_id, valores):
    _, procedure, campos = ENTIDADES[entidade]
    if acao not in ('I', 'U', 'D'):
        raise ValueError('Operação inválida.')
    if len(valores) != len(campos):
        raise ValueError('Quantidade de campos inválida.')
    with abrir_cursor(dictionary=False) as cursor:
        cursor.callproc(procedure, (acao, registro_id, *valores))

def inserir(entidade, valores):
    salvar(entidade, 'I', None, valores)

def alterar(entidade, registro_id, valores):
    salvar(entidade, 'U', registro_id, valores)

def excluir(entidade, registro_id):
    salvar(entidade, 'D', registro_id, (None,) * len(ENTIDADES[entidade][2]))
