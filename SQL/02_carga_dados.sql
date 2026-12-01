USE biblioteca_digital;
-- Dados exclusivamente fictícios. Executar uma vez, em banco novo.
START TRANSACTION;
INSERT INTO categoria (nome) VALUES ('Literatura'),('Ciências'),('História'),('Tecnologia'),('Artes'),('Matemática'),('Geografia'),('Filosofia');
INSERT INTO editora (nome) VALUES ('Horizonte Fictícia'),('Acervo Modelo'),('Aurora Didática'),('Páginas do Saber');
CREATE TEMPORARY TABLE numeros (n INT PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO numeros
WITH digito AS (SELECT 0 AS n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9)
SELECT 1 + a.n + 10*b.n + 100*c.n + 1000*d.n + 10000*e.n
FROM digito a CROSS JOIN digito b CROSS JOIN digito c CROSS JOIN digito d CROSS JOIN digito e
WHERE 1 + a.n + 10*b.n + 100*c.n + 1000*d.n + 10000*e.n <= 12000;
INSERT INTO autor (id,nome,pais)
SELECT n, CONCAT('Autor fictício ',n), ELT(1+MOD(n,4),'Brasil','Portugal','Argentina','Chile') FROM numeros WHERE n<=180;
INSERT INTO livro (id,categoria_id,editora_id,isbn,titulo,ano_publicacao)
SELECT n,1+MOD(n,8),1+MOD(n,4),CONCAT('000',LPAD(n,10,'0')),CONCAT('Livro demonstrativo ',LPAD(n,4,'0')),1980+MOD(n,47) FROM numeros WHERE n<=400;
INSERT INTO livro_autor (livro_id,autor_id,ordem,papel)
SELECT n,1+MOD(n,180),1,'AUTOR' FROM numeros WHERE n<=400;
INSERT INTO livro_autor (livro_id,autor_id,ordem,papel)
SELECT n,1+MOD(n+37,180),2,'COAUTOR' FROM numeros WHERE n<=100;
INSERT INTO exemplar (id,livro_id,tombo)
SELECT n,1+MOD(n-1,400),CONCAT('EX-',LPAD(n,5,'0')) FROM numeros WHERE n<=600;
INSERT INTO leitor (id,nome,email,cidade,ativo)
SELECT n,CONCAT('Leitor fictício ',n),CONCAT('leitor',n,'@example.invalid'),ELT(1+MOD(n,5),'São Luís','Paço do Lumiar','Raposa','São José de Ribamar','Bacabeira'),IF(MOD(n,20)=0,0,1) FROM numeros WHERE n<=1000;
-- Cada exemplar tem 20 empréstimos históricos em ciclos separados por 30 dias.
-- Dias de atraso entre zero e seis; multa demonstrativa de R$ 2,00/dia.
INSERT INTO emprestimo (exemplar_id,leitor_id,data_emprestimo,data_prevista,data_devolucao,valor_multa)
SELECT 1+MOD(n-1,600),1+MOD(n*13,1000),inicio,DATE_ADD(inicio,INTERVAL 7 DAY),DATE_ADD(inicio,INTERVAL duracao DAY),GREATEST(duracao-7,0)*2.00
FROM (SELECT n,DATE_SUB(CURRENT_DATE,INTERVAL (730-30*((n-1) DIV 600)+MOD(n-1,10)) DAY) AS inicio,1+MOD(n,13) AS duracao FROM numeros) AS base;
-- 100 empréstimos ainda abertos, alguns vencidos; leitores ativos.
INSERT INTO emprestimo (exemplar_id,leitor_id,data_emprestimo,data_prevista)
SELECT n,1+2*(n-1),DATE_SUB(CURRENT_DATE,INTERVAL (1+MOD(n,20)) DAY),DATE_ADD(DATE_SUB(CURRENT_DATE,INTERVAL (1+MOD(n,20)) DAY),INTERVAL 7 DAY)
FROM numeros WHERE n<=100;
UPDATE exemplar SET estado='EMPRESTADO' WHERE id<=100;
DROP TEMPORARY TABLE numeros;
COMMIT;
