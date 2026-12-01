"""Integração real: execute somente em banco de demonstração, após instalar 01–08."""
import getpass
import os
import sys
from pathlib import Path
from uuid import uuid4
import mysql.connector
from dotenv import load_dotenv

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0,str(RAIZ/'src'))
from db import conectar
from repositorios import crud, circulacao

load_dotenv(RAIZ/'.env')

def main():
    saida=[]
    def log(msg):
        print(msg); saida.append(msg)
    def exigir(cond,msg):
        if not cond: raise AssertionError(msg)
        log('OK: '+msg)
    def rejeitar(cursor, sql, params, codigo, descricao):
        try:
            cursor.execute(sql,params)
        except mysql.connector.Error as erro:
            exigir(erro.errno==codigo, f'{descricao} — código esperado {codigo}, recebido {erro.errno}: {erro.msg}')
        else:
            raise AssertionError('Banco aceitou operação inválida: '+descricao)
    admin=mysql.connector.connect(host=os.getenv('DB_HOST','localhost'),port=int(os.getenv('DB_PORT','3306')),database='biblioteca_digital',user='biblioteca_admin',password=getpass.getpass('Senha do administrador do projeto: '),autocommit=True)
    try:
        c=admin.cursor(dictionary=True)
        try:
            admin.start_transaction()
            try:
                rejeitar(c,'INSERT INTO categoria(nome) VALUES (%s)',('Literatura',),1062,'UNIQUE: categoria duplicada')
                rejeitar(c,'INSERT INTO exemplar(livro_id,tombo) VALUES (%s,%s)',(4294967295,'TESTE-FK'),1452,'FOREIGN KEY: livro inexistente')
                rejeitar(c,'INSERT INTO livro(categoria_id,editora_id,isbn,titulo,ano_publicacao) VALUES (1,1,%s,%s,1000)',('9999999999999','Teste CHECK'),3819,'CHECK: ano inválido')
                rejeitar(c,'INSERT INTO autor(nome,pais) VALUES (NULL,%s)',('Brasil',),1048,'NOT NULL: autor sem nome')
            finally:
                admin.rollback()
            token=uuid4().hex[:10]
            for entidade, campos, alterados in [
                ('categoria',(f'Teste {token}',),(f'Teste editado {token}',)),
                ('autor',(f'Teste {token}','Brasil'),(f'Teste editado {token}','Chile')),
                ('leitor',(f'Teste {token}',f'{token}@example.invalid','São Luís',1),(f'Teste editado {token}',f'{token}@example.invalid','Raposa',1)),
            ]:
                crud.inserir(entidade,campos)
                c.execute(f'SELECT id FROM {entidade} WHERE nome=%s',(campos[0],)) # entidade vem da lista fixa
                registro_id=c.fetchone()['id']
                try:
                    exigir(crud.consultar(entidade,registro_id)['nome']==campos[0],f'{entidade}: inserir e consultar')
                    crud.alterar(entidade,registro_id,alterados)
                    exigir(crud.consultar(entidade,registro_id)['nome']==alterados[0],f'{entidade}: alterar')
                finally:
                    crud.excluir(entidade,registro_id)
                exigir(crud.consultar(entidade,registro_id) is None,f'{entidade}: excluir')
            with conectar() as app:
                cursor=app.cursor()
                try:
                    rejeitar(cursor,'INSERT INTO categoria(nome) VALUES (%s)',('Negado '+token,),1142,'Segurança: escrita direta negada ao aplicativo')
                finally: cursor.close()
            c.execute("SELECT id FROM exemplar WHERE estado='DISPONIVEL' ORDER BY id LIMIT 1")
            exemplar=c.fetchone()['id']
            c.execute('SELECT id FROM leitor WHERE ativo=1 ORDER BY id LIMIT 1')
            leitor=c.fetchone()['id']
            c.execute('SELECT COUNT(*) AS n FROM emprestimo WHERE exemplar_id=%s',(exemplar,)); n=c.fetchone()['n']
            novo=circulacao.emprestar(leitor,exemplar)
            exigir(int(novo)>0,'Transação de empréstimo retorna identificador')
            try:
                c.execute('SELECT estado FROM exemplar WHERE id=%s',(exemplar,)); exigir(c.fetchone()['estado']=='EMPRESTADO','Empréstimo altera estado do exemplar')
                try:
                    circulacao.emprestar(leitor,exemplar)
                except mysql.connector.Error as erro:
                    exigir(erro.errno==1644,'Segundo empréstimo do mesmo exemplar rejeitado: '+erro.msg)
                else: raise AssertionError('Empréstimo duplicado aceito')
                c.execute('SELECT COUNT(*) AS n FROM emprestimo WHERE exemplar_id=%s',(exemplar,)); exigir(c.fetchone()['n']==n+1,'ROLLBACK: empréstimo duplicado não gerou registro')
                c.execute('SELECT evento FROM auditoria_emprestimo WHERE emprestimo_id=%s ORDER BY id',(novo,)); exigir([r['evento'] for r in c.fetchall()]==['EMPRESTIMO'],'Trigger de empréstimo gerou auditoria')
            finally:
                multa=circulacao.devolver(int(novo))
            exigir(float(multa)==0,'Devolução no mesmo dia sem multa')
            c.execute('SELECT estado FROM exemplar WHERE id=%s',(exemplar,)); exigir(c.fetchone()['estado']=='DISPONIVEL','Devolução libera exemplar')
            c.execute('SELECT evento FROM auditoria_emprestimo WHERE emprestimo_id=%s ORDER BY id',(novo,)); exigir([r['evento'] for r in c.fetchall()]==['EMPRESTIMO','DEVOLUCAO'],'Trigger de devolução gerou auditoria')
            try:
                circulacao.devolver(int(novo))
            except mysql.connector.Error as erro:
                exigir(erro.errno==1644,'Segunda devolução rejeitada: '+erro.msg)
            else: raise AssertionError('Devolução duplicada aceita')
            c.execute("SELECT fn_dias_atraso('2026-01-01','2026-01-04') AS dias,fn_calcular_multa('2026-01-01','2026-01-04') AS multa")
            r=c.fetchone(); exigir(r['dias']==3 and r['multa']==6,'Funções calculam três dias e R$ 6,00')
            c.execute("SELECT COUNT(*) AS n FROM exemplar x LEFT JOIN emprestimo p ON p.exemplar_aberto=x.id WHERE (x.estado='EMPRESTADO')<>(p.id IS NOT NULL)"); exigir(c.fetchone()['n']==0,'Consistência de estado entre acervo e empréstimos')
            log('Todos os testes de integração passaram. O empréstimo de teste permanece no histórico.')
        finally: c.close()
    except Exception as erro:
        log(f'FALHA: {type(erro).__name__}: {erro}')
        raise
    finally:
        admin.close()
        pasta=RAIZ/'docs'/'evidencias'; pasta.mkdir(exist_ok=True)
        (pasta/'testes_mysql.txt').write_text('\n'.join(saida)+'\n',encoding='utf-8')

if __name__=='__main__': main()
