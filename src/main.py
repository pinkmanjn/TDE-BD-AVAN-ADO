"""Menu de linha de comando. Execute: python src/main.py"""
from decimal import Decimal
from mysql.connector import Error
from repositorios import crud, circulacao


def mostrar(registros):
    if not registros:
        print('Nenhum registro encontrado.')
        return
    for registro in registros:
        print(' | '.join(f'{chave}: {valor}' for chave, valor in registro.items()))


def id_positivo(rotulo):
    valor = int(input(rotulo))
    if valor <= 0:
        raise ValueError('O identificador deve ser positivo.')
    return valor


def ler_campos(entidade, atual=None):
    valores = []
    for campo in crud.ENTIDADES[entidade][2]:
        anterior = f' [{atual[campo]}]' if atual else ''
        valor = input(f'{campo}{anterior}: ').strip()
        if not valor and atual:
            valor = atual[campo]
        if campo == 'ativo':
            valor = int(valor if valor != '' else 1)
            if valor not in (0, 1):
                raise ValueError('Use 1 para ativo e 0 para inativo.')
        elif not valor:
            raise ValueError(f'Preencha {campo}.')
        valores.append(valor)
    return valores


def paginar(buscar):
    deslocamento = 0
    while True:
        registros = buscar(30, deslocamento)
        mostrar(registros)
        if len(registros) < 30 or input('Enter para próxima página; V para voltar: ').strip():
            return
        deslocamento += 30


def menu_crud(entidade):
    print(f'\n--- Cadastro: {entidade} ---')
    print('1. Inserir  2. Listar  3. Consultar por ID  4. Alterar  5. Excluir  0. Voltar')
    opcao = input('Opção: ').strip()
    if opcao == '1':
        crud.inserir(entidade, ler_campos(entidade))
        print('Cadastro realizado.')
    elif opcao == '2':
        paginar(lambda limite, inicio: crud.listar(entidade, limite, inicio))
    elif opcao in ('3','4','5'):
        registro_id = id_positivo('ID: ')
        atual = crud.consultar(entidade, registro_id)
        if atual is None:
            print('Registro não encontrado.')
            return
        if opcao == '3':
            mostrar([atual])
        elif opcao == '4':
            crud.alterar(entidade, registro_id, ler_campos(entidade, atual))
            print('Cadastro atualizado.')
        elif input('Confirma exclusão? (s/N): ').strip().lower() == 's':
            crud.excluir(entidade, registro_id)
            print('Cadastro excluído.')
    elif opcao != '0':
        print('Opção inválida.')


def mensagem_erro(erro):
    if erro.errno == 1062:
        return 'Registro duplicado: confira os dados exclusivos.'
    if erro.errno in (1451,1452):
        return 'Operação impedida: há vínculo com outro registro ou ID inexistente.'
    if erro.errno == 3819:
        return 'Dados rejeitados por uma regra de integridade.'
    if erro.errno == 1644:
        return erro.msg
    if erro.errno in (1045,1044,2003,2005):
        return 'Falha de conexão ou permissão. Confira MySQL, usuário e .env.'
    return f'Falha no banco (código {erro.errno}). Confira os dados e a configuração.'


def main():
    while True:
        print('\n========== BIBLIOTECA DIGITAL ==========')
        print('1. Categorias\n2. Autores\n3. Leitores\n4. Acervo\n5. Exemplares disponíveis\n6. Registrar empréstimo\n7. Registrar devolução\n8. Empréstimos abertos\n9. Multas apuradas\n0. Sair')
        try:
            opcao = input('Opção: ').strip()
            if opcao == '0':
                print('Sistema encerrado.')
                break
            if opcao in ('1','2','3'):
                menu_crud({'1':'categoria','2':'autor','3':'leitor'}[opcao])
            elif opcao in ('4','5','8','9'):
                nome = {'4':'acervo','5':'disponiveis','8':'abertos','9':'multas'}[opcao]
                paginar(lambda limite, inicio: circulacao.relatorio(nome, limite, inicio))
            elif opcao == '6':
                identificador = circulacao.emprestar(id_positivo('ID do leitor: '), id_positivo('ID do exemplar: '))
                print(f'Empréstimo #{identificador} registrado. Prazo: 7 dias.')
            elif opcao == '7':
                multa = circulacao.devolver(id_positivo('ID do empréstimo: '))
                print(f'Devolução registrada. Multa apurada: R$ {Decimal(str(multa)):.2f}')
            else:
                print('Opção inválida.')
        except Error as erro:
            print('Erro:', mensagem_erro(erro))
        except ValueError as erro:
            print('Entrada inválida:', erro)
        except (KeyboardInterrupt, EOFError):
            print('\nSistema encerrado.')
            break

if __name__ == '__main__':
    main()
