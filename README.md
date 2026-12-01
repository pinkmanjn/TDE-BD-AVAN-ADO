# Biblioteca Digital

Sistema acadêmico para gerenciamento de uma biblioteca física, desenvolvido com **Python** e **MySQL**. O projeto permite administrar leitores, autores e categorias, consultar o acervo e controlar empréstimos, devoluções e multas.

## Funcionalidades

- Cadastro, consulta, atualização e exclusão de leitores, autores e categorias.
- Consulta de livros e exemplares disponíveis.
- Registro de empréstimos e devoluções.
- Cálculo de multas por atraso.
- Relatórios de empréstimos e disponibilidade do acervo.
- Controle de acesso ao banco de dados por usuários e permissões específicas.
- Auditoria de operações por meio de triggers.

## Tecnologias

- Python 3.10+
- MySQL 8.0.18+
- InnoDB
- Interface de terminal

## Regras de negócio

- O prazo padrão de empréstimo é de **7 dias corridos**.
- A multa por atraso é de **R$ 2,00 por dia**.
- Leitores inativos não podem realizar empréstimos.
- Um exemplar indisponível não pode ser emprestado.
- Cadastros vinculados ao histórico de empréstimos não podem ser excluídos.

## Estrutura do projeto

```text
biblioteca-digital/
├── docs/
│   ├── DER.png
│   ├── DER.dot
│   ├── dicionario_dados.md
│   └── otimizacao.md
├── sql/
│   ├── 01_esquema.sql
│   ├── 02_carga_dados.sql
│   ├── 03_views.sql
│   ├── 04_rotinas.sql
│   ├── 05_triggers.sql
│   ├── 06_seguranca.sql
│   ├── 07_consultas.sql
│   └── 08_indices.sql
├── src/
│   ├── db.py
│   ├── main.py
│   └── repositorios/
│       ├── crud.py
│       └── circulacao.py
├── tests/
│   ├── medir_indices.py
│   └── testar_mysql.py
├── .env.example
├── .gitignore
├── requirements.txt
└── README.md
```

## Como executar

### 1. Pré-requisitos

Instale:

- Python 3.10 ou superior;
- MySQL Server 8.0.18 ou superior;
- Git.

### 2. Instale as dependências

Na pasta raiz do projeto, crie e ative um ambiente virtual:

```bash
python -m venv .venv
```

No Windows PowerShell:

```powershell
.\.venv\Scripts\Activate.ps1
```

No Linux ou macOS:

```bash
source .venv/bin/activate
```

Instale as dependências:

```bash
python -m pip install -r requirements.txt
```

### 3. Configure o banco de dados

No MySQL, execute os scripts na ordem indicada:

```sql
SOURCE sql/01_esquema.sql;
SOURCE sql/02_carga_dados.sql;
SOURCE sql/03_views.sql;
SOURCE sql/04_rotinas.sql;
SOURCE sql/05_triggers.sql;
SOURCE sql/06_seguranca.sql;
```

Os scripts criam a estrutura do banco, inserem dados de exemplo e configuram views, rotinas, triggers e permissões.

### 4. Configure as variáveis de ambiente

Copie o arquivo `.env.example` para `.env`:

Windows PowerShell:

```powershell
Copy-Item .env.example .env
```

Linux ou macOS:

```bash
cp .env.example .env
```

Edite o `.env` com as credenciais e configurações do banco de dados. **Não publique esse arquivo nem compartilhe senhas.**

### 5. Execute o projeto

Com o MySQL em execução e as configurações definidas:

```bash
python src/main.py
```

## Modelo de dados

O banco de dados possui **9 tabelas**, incluindo o relacionamento muitos-para-muitos entre livros e autores.

![Diagrama Entidade-Relacionamento](docs/DER.png)

Para mais detalhes sobre as tabelas, relacionamentos e regras do banco, consulte o [dicionário de dados](docs/dicionario_dados.md).

## Testes e otimização

Para validar a conexão e as operações do banco:

```bash
python tests/testar_mysql.py
```

Para executar a medição de desempenho dos índices:

```bash
python tests/medir_indices.py antes
python tests/medir_indices.py depois
```

As consultas e os índices adicionais estão nos arquivos `sql/07_consultas.sql` e `sql/08_indices.sql`. Consulte também a documentação de [otimização](docs/otimizacao.md).

---

Projeto acadêmico de gerenciamento de biblioteca física. Os dados de exemplo são sintéticos.
