USE biblioteca_digital;
-- Executar SOMENTE depois de registrar o EXPLAIN antes dos índices.
CREATE INDEX ix_emp_saida ON emprestimo(data_emprestimo);
CREATE INDEX ix_emp_retorno ON emprestimo(data_devolucao);
CREATE INDEX ix_emp_aberto_prazo ON emprestimo(data_devolucao,data_prevista);
CREATE INDEX ix_leitor_cidade_ativo ON leitor(cidade,ativo);
CREATE INDEX ix_livro_ano_titulo ON livro(ano_publicacao,titulo);
CREATE INDEX ix_autor_nome ON autor(nome);
CREATE INDEX ix_exemplar_estado_livro ON exemplar(estado,livro_id);
CREATE INDEX ix_auditoria_evento_data ON auditoria_emprestimo(evento,ocorrido_em);
ANALYZE TABLE emprestimo,leitor,livro,autor,exemplar,auditoria_emprestimo;
