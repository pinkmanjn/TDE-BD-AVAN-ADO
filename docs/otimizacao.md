# Otimização de consultas

A carga inclui 12.100 empréstimos (12.000 históricos e 100 abertos) para permitir observar o plano do otimizador. Os scripts não inventam medições. Execute a fase antes, aplique `08_indices.sql` e execute a fase depois, no mesmo banco e dia, antes dos testes que modificam os dados. O programa `tests/medir_indices.py` grava EXPLAIN e EXPLAIN ANALYZE completos, mediana de sete execuções e a tabela comparativa em `docs/evidencias/`. As linhas examinadas/produzidas reais por operador são exibidas no EXPLAIN ANALYZE; a coluna rows do EXPLAIN tradicional é estimativa.

| Consulta | Índice candidato | Justificativa |
|---|---|---|
| 01 — empréstimos em intervalo | ix_emp_saida | B-tree simples: busca por intervalo de data_emprestimo. |
| 02 — devoluções em intervalo | ix_emp_retorno | B-tree simples: restringe o intervalo de data_devolucao; o índice composto abaixo também pode atender. |
| 03 — abertos vencidos | ix_emp_aberto_prazo | Composto: igualdade IS NULL na primeira coluna, seguida de faixa em data_prevista. |

Índices adicionais, abrangendo seis tabelas no total:

| Tabela / índice | Campos | Justificativa |
|---|---|---|
| leitor / ix_leitor_cidade_ativo | cidade, ativo | Relatórios por cidade e situação; cidade primeiro, por ser mais seletiva que booleano. |
| livro / ix_livro_ano_titulo | ano_publicacao, titulo | Busca por ano e, dentro do ano, título; pode cobrir consultas que selecionem só estes campos e PK. |
| autor / ix_autor_nome | nome | Pesquisa por prefixo ou ordenação por nome. |
| exemplar / ix_exemplar_estado_livro | estado, livro_id | Filtra disponibilidade e permite agrupar por livro dentro do estado. |
| auditoria_emprestimo / ix_auditoria_evento_data | evento, ocorrido_em | Filtra tipo de evento e intervalo temporal; útil à medida que o histórico aumenta. |

A PK e índices de FKs/UNIQUE já existentes fazem parte da linha de base. Os índices adicionais têm custo de armazenamento e manutenção; o índice simples de devolução pode ser redundante com o composto. Se não melhorar a consulta 02, discuta sua retirada depois de registrar a experiência. Não se deve exigir que o MySQL escolha um índice: tabelas pequenas ou predicados pouco seletivos podem favorecer varredura.

## Comparativo a preencher pela execução automatizada

| Consulta | Acesso antes/depois | Linhas antes/depois | Tempo antes/depois | Resultado |
|---|---|---|---|---|
| 01 | Pendente | Pendente | Pendente | Não medido |
| 02 | Pendente | Pendente | Pendente | Não medido |
| 03 | Pendente | Pendente | Pendente | Não medido |

Atenção: não substitua esta pendência por valores hipotéticos. Inclua `docs/evidencias/comparativo.md` e os dois JSON na entrega após execução real e complemente a análise com a interpretação dos planos.
