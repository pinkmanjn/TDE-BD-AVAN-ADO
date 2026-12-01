# Dicionário de dados e modelo lógico

MySQL 8.0.18+, InnoDB, UTF-8 (`utf8mb4`). PK = chave primária; FK = estrangeira; UQ = única; NN = NOT NULL; AI = AUTO_INCREMENT. Colunas sem NN aceitam NULL. `UNSIGNED` se aplica aos identificadores inteiros e às colunas numéricas indicadas no esquema. As regras abaixo complementam o modelo físico em `sql/01_esquema.sql`.

## 1. categoria — classificação temática
| Coluna | Tipo | Chaves/regras |
|---|---|---|
| id | INT UNSIGNED | PK, AI |
| nome | VARCHAR(80) | NN, UQ, não vazio |

## 2. autor — autoria intelectual
| Coluna | Tipo | Chaves/regras |
|---|---|---|
| id | INT UNSIGNED | PK, AI |
| nome | VARCHAR(150) | NN, não vazio |
| pais | VARCHAR(80) | NN, padrão Brasil |

## 3. editora — organização responsável pela publicação
| Coluna | Tipo | Chaves/regras |
|---|---|---|
| id | INT UNSIGNED | PK, AI |
| nome | VARCHAR(120) | NN, UQ |

## 4. livro — registro bibliográfico de uma edição
| Coluna | Tipo | Chaves/regras |
|---|---|---|
| id | INT UNSIGNED | PK, AI |
| categoria_id | INT UNSIGNED | NN, FK categoria.id |
| editora_id | INT UNSIGNED | NN, FK editora.id |
| isbn | CHAR(13) | NN, UQ; códigos fictícios na carga; não valida dígito verificador |
| titulo | VARCHAR(200) | NN |
| ano_publicacao | SMALLINT UNSIGNED | NN, 1450 a 2100 |

## 5. livro_autor — vínculo N:N entre livros e autores
| Coluna | Tipo | Chaves/regras |
|---|---|---|
| livro_id | INT UNSIGNED | PK composta, FK livro.id |
| autor_id | INT UNSIGNED | PK composta, FK autor.id |
| ordem | SMALLINT UNSIGNED | NN, padrão 1, maior que zero; UQ com livro_id |
| papel | ENUM | NN, AUTOR/COAUTOR/ORGANIZADOR, padrão AUTOR |

## 6. exemplar — unidade física individual
| Coluna | Tipo | Chaves/regras |
|---|---|---|
| id | INT UNSIGNED | PK, AI |
| livro_id | INT UNSIGNED | NN, FK livro.id |
| tombo | VARCHAR(30) | NN, UQ |
| estado | ENUM | NN, DISPONIVEL/EMPRESTADO/MANUTENCAO, padrão DISPONIVEL |

## 7. leitor — usuário da biblioteca
| Coluna | Tipo | Chaves/regras |
|---|---|---|
| id | INT UNSIGNED | PK, AI |
| nome | VARCHAR(150) | NN, não vazio |
| email | VARCHAR(150) | NN, UQ, formato básico com @ e ponto |
| cidade | VARCHAR(100) | NN |
| ativo | BOOLEAN | NN, padrão TRUE, CHECK 0 ou 1 |
| criado_em | DATETIME | NN, padrão CURRENT_TIMESTAMP |

## 8. emprestimo — circulação e histórico
| Coluna | Tipo | Chaves/regras |
|---|---|---|
| id | BIGINT UNSIGNED | PK, AI |
| exemplar_id | INT UNSIGNED | NN, FK exemplar.id |
| leitor_id | INT UNSIGNED | NN, FK leitor.id |
| data_emprestimo | DATE | NN |
| data_prevista | DATE | NN, >= data_emprestimo |
| data_devolucao | DATE | NULL significa aberto; se preenchida, >= data_emprestimo |
| valor_multa | DECIMAL(10,2) | NN, padrão 0, não negativo e zero enquanto aberto |
| exemplar_aberto | INT UNSIGNED | Gerada STORED, UQ; id do exemplar se aberto, NULL se encerrado |

## 9. auditoria_emprestimo — eventos de circulação após instalação dos triggers
| Coluna | Tipo | Chaves/regras |
|---|---|---|
| id | BIGINT UNSIGNED | PK, AI |
| emprestimo_id | BIGINT UNSIGNED | NN, FK emprestimo.id |
| evento | ENUM | NN, EMPRESTIMO/DEVOLUCAO |
| ocorrido_em | DATETIME(6) | NN, CURRENT_TIMESTAMP(6) |
| usuario_sql | VARCHAR(288) | NN, usuário da conexão que iniciou o evento |

## Cardinalidades e exclusões

| Relacionamento | Cardinalidade | ON DELETE e justificativa |
|---|---|---|
| categoria → livro | 1 : 0..N | RESTRICT: preservar classificação de livros existentes. |
| editora → livro | 1 : 0..N | RESTRICT: preservar referência editorial. |
| livro → livro_autor | 1 : 0..N | CASCADE: associação não tem significado sem o livro. |
| autor → livro_autor | 1 : 0..N | RESTRICT: não apagar autoria vinculada. |
| livro → exemplar | 1 : 0..N | RESTRICT: preservar unidades físicas. |
| exemplar → emprestimo | 1 : 0..N | RESTRICT: preservar histórico de circulação. |
| leitor → emprestimo | 1 : 0..N | RESTRICT: preservar o histórico do leitor; pode ser desativado. |
| emprestimo → auditoria_emprestimo | 1 : 0..N | RESTRICT: preservar referência do evento. |

Cada FK obrigatória aponta para exatamente um pai; cada pai pode ter zero ou mais filhos. Livro e autor têm relacionamento N:N resolvido por livro_autor, com atributos próprios ordem e papel. O sistema não exige pelo banco que todo livro tenha autor ou exemplar no momento do cadastro; a carga contém ambos.

## Normalização (3FN)

Os atributos são atômicos (1FN) e as entidades não repetem grupos de colunas. Em chaves simples não há dependência parcial; na associativa, os dados de autoria dependem do vínculo inteiro (2FN). Análise individual da 3FN:

- **categoria:** nome depende da chave de categoria, sem dados de livros.
- **autor:** nome e país descrevem o autor; autoria pertence à tabela associativa.
- **editora:** nome descreve a editora e não seus livros.
- **livro:** os atributos bibliográficos dependem da edição; nomes de categoria e editora não são repetidos.
- **livro_autor:** ordem e papel caracterizam a relação, sem repetir título ou nome do autor. (livro_id, ordem) também é chave candidata.
- **exemplar:** tombo e vínculo com livro dependem do exemplar; há desnormalização controlada de estado, explicada abaixo.
- **leitor:** dados cadastrais dependem da identidade do leitor; nenhum dado de empréstimo é repetido.
- **emprestimo:** datas e leitor/exemplar descrevem a operação; multa e chave de exemplar aberto são derivados explicitamente documentados.
- **auditoria_emprestimo:** atributos caracterizam cada evento; não copia dados cadastrais nem datas do empréstimo.

### Desnormalizações intencionais e invariantes

1. `exemplar.estado` mantém a disponibilidade operacional, incluindo manutenção. O estado EMPRESTADO é redundante com a existência de um empréstimo aberto; procedures bloqueiam o exemplar e atualizam ambas as tabelas na mesma transação. O aplicativo não recebe permissão de escrita direta. Administradores devem usar as rotinas para circulação; o teste verifica consistência.
2. `emprestimo.exemplar_aberto` é uma coluna gerada para impor unicidade condicional: múltiplos NULL são permitidos, mas não dois empréstimos abertos para a mesma unidade.
3. `valor_multa` guarda o valor apurado no encerramento para histórico; as funções usam R$ 2,00 por dia e o trigger valida a apuração. Não representa pagamento recebido. Não há módulo de cobrança financeira.

## Regras operacionais

Prazo de sete dias corridos; multa de R$ 2,00 por dia de atraso, sem cobrança antecipada. Leitor inativo não pode tomar novos empréstimos, mas pode devolver. Exemplares em manutenção não podem ser emprestados. Dados originais de empréstimo e devoluções encerradas são imutáveis por trigger. A conta de aplicação não pode alterar o histórico diretamente. A carga antecede a instalação dos triggers, portanto os eventos auditados começam na utilização do sistema, sem simular histórico de auditoria inexistente.
