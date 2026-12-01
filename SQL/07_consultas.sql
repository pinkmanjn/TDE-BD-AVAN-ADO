USE biblioteca_digital;
-- 01. Empréstimos de uma semana histórica (benchmark A).
SELECT id,exemplar_id,leitor_id,data_emprestimo FROM emprestimo
WHERE data_emprestimo BETWEEN CURRENT_DATE - INTERVAL 400 DAY AND CURRENT_DATE - INTERVAL 394 DAY;
-- 02. Devoluções de uma semana histórica (benchmark B).
SELECT id,exemplar_id,leitor_id,valor_multa FROM emprestimo
WHERE data_devolucao BETWEEN CURRENT_DATE - INTERVAL 397 DAY AND CURRENT_DATE - INTERVAL 391 DAY;
-- 03. Empréstimos abertos vencidos (benchmark C).
SELECT id,leitor_id,exemplar_id,data_prevista FROM emprestimo
WHERE data_devolucao IS NULL AND data_prevista < CURRENT_DATE;
-- 04. Quais livros e leitores estão envolvidos em cada empréstimo aberto? JOIN de 4 tabelas.
SELECT p.id,r.nome,l.titulo,x.tombo,p.data_prevista FROM emprestimo p
JOIN leitor r ON r.id=p.leitor_id JOIN exemplar x ON x.id=p.exemplar_id JOIN livro l ON l.id=x.livro_id
WHERE p.data_devolucao IS NULL ORDER BY p.data_prevista,p.id;
-- 05. Quais livros tiveram mais de 25 empréstimos? GROUP BY + HAVING.
SELECT l.id,l.titulo,COUNT(*) AS total FROM livro l JOIN exemplar x ON x.livro_id=l.id
JOIN emprestimo p ON p.exemplar_id=x.id GROUP BY l.id,l.titulo HAVING COUNT(*)>25 ORDER BY total DESC,l.id;
-- 06. Quantidade de exemplares disponíveis por categoria.
SELECT categoria,SUM(disponiveis) AS disponiveis FROM vw_acervo GROUP BY categoria ORDER BY disponiveis DESC;
-- 07. Dias de atraso e multa projetada (duas funções armazenadas).
SELECT id,fn_dias_atraso(data_prevista,CURRENT_DATE) AS dias_atraso,
fn_calcular_multa(data_prevista,CURRENT_DATE) AS multa_projetada FROM emprestimo
WHERE data_devolucao IS NULL AND data_prevista<CURRENT_DATE ORDER BY dias_atraso DESC;
-- 08. Top 10 leitores por quantidade de empréstimos, com classificação por janela.
WITH totais AS (SELECT leitor_id,COUNT(*) AS total FROM emprestimo GROUP BY leitor_id),
ranking AS (SELECT leitor_id,total,DENSE_RANK() OVER (ORDER BY total DESC) AS posicao FROM totais)
SELECT r.nome,k.total,k.posicao FROM ranking k JOIN leitor r ON r.id=k.leitor_id ORDER BY k.posicao,r.id LIMIT 10;
-- 09. Livros com seus autores em ordem de autoria (relacionamento N:N).
SELECT l.titulo,GROUP_CONCAT(a.nome ORDER BY la.ordem SEPARATOR ', ') AS autores FROM livro l
JOIN livro_autor la ON la.livro_id=l.id JOIN autor a ON a.id=la.autor_id GROUP BY l.id,l.titulo ORDER BY l.titulo;
-- 10. Leitores sem empréstimos em aberto (subconsulta correlacionada).
SELECT r.id,r.nome FROM leitor r WHERE r.ativo=1 AND NOT EXISTS
(SELECT 1 FROM emprestimo p WHERE p.leitor_id=r.id AND p.data_devolucao IS NULL) ORDER BY r.nome;
-- 11. Total de multas apuradas por mês de devolução (não significa pagamento recebido).
SELECT DATE_FORMAT(data_devolucao,'%Y-%m') AS mes,SUM(valor_multa) AS multa_total FROM emprestimo
WHERE data_devolucao IS NOT NULL GROUP BY mes ORDER BY mes;
-- 12. Acervo com mais de um exemplar indisponível.
SELECT * FROM vw_acervo WHERE total_exemplares-disponiveis>1 ORDER BY titulo;
