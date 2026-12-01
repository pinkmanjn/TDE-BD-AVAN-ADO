-- Executar com conta administrativa do servidor. Guarde as senhas aleatórias exibidas.
-- MySQL 8.0.18+. Não publicar as senhas nem o arquivo .env.
USE biblioteca_digital;
CREATE USER 'biblioteca_admin'@'localhost' IDENTIFIED BY RANDOM PASSWORD;
CREATE USER 'biblioteca_app'@'localhost' IDENTIFIED BY RANDOM PASSWORD;
CREATE ROLE 'biblioteca_operador';
GRANT ALL PRIVILEGES ON biblioteca_digital.* TO 'biblioteca_admin'@'localhost';
GRANT SELECT ON biblioteca_digital.categoria TO 'biblioteca_operador';
GRANT SELECT ON biblioteca_digital.autor TO 'biblioteca_operador';
GRANT SELECT ON biblioteca_digital.leitor TO 'biblioteca_operador';
GRANT SELECT ON biblioteca_digital.vw_acervo TO 'biblioteca_operador';
GRANT SELECT ON biblioteca_digital.vw_exemplares_disponiveis TO 'biblioteca_operador';
GRANT SELECT ON biblioteca_digital.vw_emprestimos_abertos TO 'biblioteca_operador';
GRANT SELECT ON biblioteca_digital.vw_multas_leitor TO 'biblioteca_operador';
GRANT EXECUTE ON PROCEDURE biblioteca_digital.sp_gerir_categoria TO 'biblioteca_operador';
GRANT EXECUTE ON PROCEDURE biblioteca_digital.sp_gerir_autor TO 'biblioteca_operador';
GRANT EXECUTE ON PROCEDURE biblioteca_digital.sp_gerir_leitor TO 'biblioteca_operador';
GRANT EXECUTE ON PROCEDURE biblioteca_digital.sp_emprestar TO 'biblioteca_operador';
GRANT EXECUTE ON PROCEDURE biblioteca_digital.sp_devolver TO 'biblioteca_operador';
GRANT 'biblioteca_operador' TO 'biblioteca_app'@'localhost';
SET DEFAULT ROLE 'biblioteca_operador' TO 'biblioteca_app'@'localhost';
SHOW GRANTS FOR 'biblioteca_app'@'localhost' USING 'biblioteca_operador';
