USE biblioteca_digital;
CREATE VIEW vw_acervo AS
SELECT l.id,l.titulo,c.nome AS categoria,e.nome AS editora,
       COUNT(x.id) AS total_exemplares,
       SUM(CASE WHEN x.estado='DISPONIVEL' THEN 1 ELSE 0 END) AS disponiveis
FROM livro l JOIN categoria c ON c.id=l.categoria_id JOIN editora e ON e.id=l.editora_id
LEFT JOIN exemplar x ON x.livro_id=l.id
GROUP BY l.id,l.titulo,c.nome,e.nome;
CREATE VIEW vw_emprestimos_abertos AS
SELECT p.id AS emprestimo_id,r.nome AS leitor,l.titulo,x.tombo,p.data_emprestimo,p.data_prevista,
       GREATEST(DATEDIFF(CURRENT_DATE,p.data_prevista),0) AS dias_atraso
FROM emprestimo p JOIN leitor r ON r.id=p.leitor_id JOIN exemplar x ON x.id=p.exemplar_id JOIN livro l ON l.id=x.livro_id
WHERE p.data_devolucao IS NULL;
CREATE VIEW vw_multas_leitor AS
SELECT r.id,r.nome,COUNT(p.id) AS devolucoes,COALESCE(SUM(p.valor_multa),0) AS multas_apuradas
FROM leitor r LEFT JOIN emprestimo p ON p.leitor_id=r.id AND p.data_devolucao IS NOT NULL
GROUP BY r.id,r.nome;
CREATE VIEW vw_exemplares_disponiveis AS
SELECT x.id,x.tombo,l.titulo FROM exemplar x JOIN livro l ON l.id=x.livro_id WHERE x.estado='DISPONIVEL';
