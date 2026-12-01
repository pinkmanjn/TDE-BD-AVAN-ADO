# Biblioteca Digital

Projeto Integrador — Banco de Dados com Backend em Python  
Professor: Prof. Dr. Thiago Nelson Faria dos Reis

Sistema acadêmico de gestão de biblioteca física: cadastro de leitores, categorias e autores, consulta ao acervo e controle transacional de empréstimos, devoluções e multas. Implementado com MySQL 8.0.18+ (InnoDB), Python 3.10+ e interface de terminal. Não usa cenário de e-commerce. A API opcional não foi implementada.

## Equipe

Preencha com os dados reais antes da entrega. Não publique senhas ou informações além das necessárias.

| Nome | Matrícula | E-mail |
|---|---|---|
| A preencher | A preencher | A preencher |

## Modelo de dados

![DER da Biblioteca Digital](docs/DER.png)

O [dicionário de dados](docs/dicionario_dados.md) descreve todas as nove tabelas, normalização, cardinalidades e regras de exclusão. O [modelo físico](sql/01_esquema.sql) contém as definições executáveis. Livro e autor formam uma relação N:N com ordem e papel próprios.

## Instalação (Windows, Linux ou macOS)

1. Instale MySQL Server e MySQL Client 8.0.18 ou superior (não MariaDB), Python 3.10+ e Git. Confirme as versões no terminal: `mysql --version` e `python --version` (no Windows, use `py` se necessário). Inicie o serviço MySQL. Execute todos os comandos seguintes a partir da raiz deste projeto.
2. Crie o ambiente virtual:

```bash
python -m venv .venv
```

Windows PowerShell: `.\.venv\Scripts\Activate.ps1` (ou execute `.venv\Scripts\python.exe` diretamente). Linux/macOS: `source .venv/bin/activate`.

```bash
python -m pip install -r requirements.txt
```

3. Abra o cliente do MySQL com uma conta que possa criar banco, rotinas, usuários e roles (ex.: administrador local/root, exclusivamente para instalação). O backend **nunca** utiliza root. Execute `mysql -u root -p` e, no prompt `mysql>`, execute um comando de cada vez, verificando que não houve erros. Use uma instância de laboratório limpa: os scripts são de instalação única, não de migração e não removem bases existentes. Não execute em produção.

```sql
SOURCE sql/01_esquema.sql;
SOURCE sql/02_carga_dados.sql;
SOURCE sql/03_views.sql;
SOURCE sql/04_rotinas.sql;
SOURCE sql/05_triggers.sql;
SOURCE sql/06_seguranca.sql;
EXIT;
```

As duas senhas aleatórias de instalação aparecem na saída do script 06; guarde cada uma privadamente, sem captura de tela pública. As contas são `biblioteca_admin` (administração apenas do banco do projeto) e `biblioteca_app` (role com SELECT e EXECUTE específicos, sem escrita direta). Se não puder usar SOURCE pelo caminho relativo, informe o caminho absoluto, usando barras `/`. O instalador deve manter a conta definidora das rotinas/views/triggers existente. Em um ambiente de produção, prefira um definer dedicado com privilégios mínimos.

4. Copie `.env.example` para `.env` na raiz. No PowerShell: `Copy-Item .env.example .env`; em Linux/macOS: `cp .env.example .env`. Edite `DB_PASSWORD` com a senha gerada para `biblioteca_app`; use aspas simples se necessário para preservar caracteres especiais (escape uma aspa simples literal com `\'`). Não inclua `.env` no Git. O padrão usa servidor local; o script de segurança só permite contas em localhost.

5. **Antes de instalar os índices adicionais**, rode o benchmark com a conta administrativa do projeto (a senha é solicitada e não armazenada):

```bash
python tests/medir_indices.py antes
```

6. Abra `mysql -u biblioteca_admin -p` na raiz, execute as consultas e crie os índices:

```sql
SOURCE sql/07_consultas.sql;
SOURCE sql/08_indices.sql;
EXIT;
```

7. Sem alterar a carga e no mesmo dia, execute:

```bash
python tests/medir_indices.py depois
python tests/testar_mysql.py
python src/main.py
```

O comparativo e as evidências dos testes reais serão gravados em `docs/evidencias/`. Os testes inserem e apagam cadastros fictícios e deixam um empréstimo encerrado e seus eventos de auditoria no histórico. Leia e interprete o comparativo gerado antes da entrega. Em caso de falha, corrija o problema e repita os testes; não declare aprovação sem evidência. Consulte [otimização](docs/otimizacao.md).

## Como usar

O menu oferece CRUD completo de categoria, autor e leitor (inserir, listar, consultar por ID, alterar e excluir). Os cadastros vinculados ao histórico não podem ser excluídos; desative leitores quando necessário. O acervo inicial e os exemplares são preparados pelo SQL; não há CRUD de livros/exemplares no menu, pois o mínimo exigido é de três entidades. Os relatórios são paginados de 30 em 30 linhas.

Para demonstrar circulação: consulte exemplares disponíveis (opção 5); use um ID disponível e um leitor ativo (opção 3). Registre empréstimo (opção 6); anote o ID retornado. Tente emprestar o mesmo exemplar novamente para observar a recusa. Registre devolução (opção 7) pelo ID do empréstimo. Confira a disponibilidade, o relatório de abertos e as multas.

Regras de negócio escolhidas para o projeto: prazo de 7 dias corridos, multa de R$ 2 por dia de atraso, leitor inativo não pode tomar empréstimos, exemplar indisponível não pode ser emprestado. A multa é valor apurado, não pagamento recebido. Dados são sintéticos; ISBNs são identificadores fictícios, não ISBNs comerciais válidos. O log de eventos começa após a instalação dos triggers.

## Requisitos do enunciado

| Critério | Implementação |
|---|---|
| Modelagem e 3FN | 9 tabelas, relação N:N, DER e dicionário com exceções de normalização justificadas |
| Integridade | PK, FK, UNIQUE, NOT NULL, DEFAULT, CHECK, InnoDB e 4 testes de rejeição |
| Carga | 12.100 empréstimos, 600 exemplares, 400 livros, 1.000 leitores |
| Consultas | 12 consultas comentadas, JOIN, HAVING, CTE, janela e subconsulta |
| Otimização | 3 consultas medidas antes/depois, 8 índices adicionais em 6 tabelas |
| Views | 4 |
| Transações | 2 procedures atômicas com START TRANSACTION, COMMIT e ROLLBACK |
| Rotinas | 5 procedures e 2 funções usadas na consulta 07 |
| Triggers | 3: auditoria de inserção, validação de atualização e auditoria de devolução |
| Segurança | 2 contas, 1 role, GRANT de menor privilégio |
| Python | 3 CRUDs, conexão reutilizável, parâmetros, tratamento de erros e fechamento |
| GitHub | Estrutura pronta; histórico, branches, PRs, issues e publicação devem ser realizados pela equipe |

## Estrutura

```text
biblioteca-digital/
├── README.md
├── .env.example
├── .gitignore
├── requirements.txt
├── docs/
│   ├── DER.png
│   ├── DER.dot
│   ├── dicionario_dados.md
│   ├── otimizacao.md
│   └── roteiro_apresentacao.md
├── sql/
│   ├── 01_esquema.sql ... 08_indices.sql
└── src/
    ├── db.py
    ├── main.py
    └── repositorios/
        ├── crud.py
        └── circulacao.py
```

Também há `tests/medir_indices.py` e `tests/testar_mysql.py`.

## GitHub e entrega individual

Crie um repositório vazio no GitHub; pode ser público ou privado com o professor `thiagonelson@gmail.com` adicionado como colaborador. Para iniciar o repositório local: `git init -b main`. Organize issues por módulo e branches de trabalho. Exemplo: `git switch -c feat/modelagem`, `git add sql/01_esquema.sql docs/DER.* docs/dicionario_dados.md`, `git commit -m "feat: modelagem e restricoes do acervo"`. Cada integrante deve revisar, implementar ou melhorar seu módulo, realizar seus próprios commits autênticos e abrir um Pull Request. Não atribua contribuições fictícias. Combine a integração com a equipe e revise os arquivos antes de `git push`. Não publique senhas nem evidências que as exibam. Consulte o [roteiro](docs/roteiro_apresentacao.md) para divisão sugerida e entrega.

Cada aluno deve enviar individualmente o link do mesmo repositório e o comprovante de acesso pelo professor, conforme enunciado. O código fornecido ainda requer execução em servidor MySQL para validar os resultados; não foi publicado nem submetido automaticamente.
