USE biblioteca_digital;
DELIMITER $$
CREATE FUNCTION fn_dias_atraso(p_prevista DATE,p_referencia DATE)
RETURNS INT DETERMINISTIC NO SQL
RETURN GREATEST(DATEDIFF(p_referencia,p_prevista),0)$$
CREATE FUNCTION fn_calcular_multa(p_prevista DATE,p_referencia DATE)
RETURNS DECIMAL(10,2) DETERMINISTIC NO SQL
RETURN fn_dias_atraso(p_prevista,p_referencia)*2.00$$

CREATE PROCEDURE sp_gerir_categoria(IN p_acao CHAR(1), IN p_id INT UNSIGNED, IN p_nome VARCHAR(80))
SQL SECURITY DEFINER
BEGIN
    CASE p_acao
        WHEN 'I' THEN INSERT INTO categoria(nome) VALUES(p_nome);
        WHEN 'U' THEN
            IF NOT EXISTS(SELECT 1 FROM categoria WHERE id=p_id) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Categoria inexistente'; END IF;
            UPDATE categoria SET nome=p_nome WHERE id=p_id;
        WHEN 'D' THEN
            DELETE FROM categoria WHERE id=p_id;
            IF ROW_COUNT()=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Categoria inexistente'; END IF;
        ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Operação inválida';
    END CASE;
END$$
CREATE PROCEDURE sp_gerir_autor(IN p_acao CHAR(1), IN p_id INT UNSIGNED, IN p_nome VARCHAR(150), IN p_pais VARCHAR(80))
SQL SECURITY DEFINER
BEGIN
    CASE p_acao
        WHEN 'I' THEN INSERT INTO autor(nome,pais) VALUES(p_nome,p_pais);
        WHEN 'U' THEN
            IF NOT EXISTS(SELECT 1 FROM autor WHERE id=p_id) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Autor inexistente'; END IF;
            UPDATE autor SET nome=p_nome,pais=p_pais WHERE id=p_id;
        WHEN 'D' THEN
            DELETE FROM autor WHERE id=p_id;
            IF ROW_COUNT()=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Autor inexistente'; END IF;
        ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Operação inválida';
    END CASE;
END$$
CREATE PROCEDURE sp_gerir_leitor(IN p_acao CHAR(1), IN p_id INT UNSIGNED, IN p_nome VARCHAR(150), IN p_email VARCHAR(150), IN p_cidade VARCHAR(100), IN p_ativo TINYINT)
SQL SECURITY DEFINER
BEGIN
    CASE p_acao
        WHEN 'I' THEN INSERT INTO leitor(nome,email,cidade,ativo) VALUES(p_nome,p_email,p_cidade,p_ativo);
        WHEN 'U' THEN
            IF NOT EXISTS(SELECT 1 FROM leitor WHERE id=p_id) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leitor inexistente'; END IF;
            UPDATE leitor SET nome=p_nome,email=p_email,cidade=p_cidade,ativo=p_ativo WHERE id=p_id;
        WHEN 'D' THEN
            DELETE FROM leitor WHERE id=p_id;
            IF ROW_COUNT()=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leitor inexistente'; END IF;
        ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Operação inválida';
    END CASE;
END$$

-- Transação 1: bloqueia leitor e exemplar; cria empréstimo, muda estado e registra auditoria.
CREATE PROCEDURE sp_emprestar(IN p_leitor INT UNSIGNED, IN p_exemplar INT UNSIGNED, OUT p_id BIGINT UNSIGNED)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_ativo TINYINT DEFAULT NULL;
    DECLARE v_estado VARCHAR(20) DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    SELECT ativo INTO v_ativo FROM leitor WHERE id=p_leitor FOR UPDATE;
    IF v_ativo IS NULL OR v_ativo=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Leitor inexistente ou inativo'; END IF;
    SELECT estado INTO v_estado FROM exemplar WHERE id=p_exemplar FOR UPDATE;
    IF v_estado IS NULL OR v_estado<>'DISPONIVEL' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Exemplar indisponível ou inexistente'; END IF;
    INSERT INTO emprestimo(exemplar_id,leitor_id,data_emprestimo,data_prevista)
    VALUES(p_exemplar,p_leitor,CURRENT_DATE,DATE_ADD(CURRENT_DATE,INTERVAL 7 DAY));
    SET p_id=LAST_INSERT_ID();
    UPDATE exemplar SET estado='EMPRESTADO' WHERE id=p_exemplar;
    COMMIT;
END$$

-- Transação 2: bloqueia exemplar antes do empréstimo, na mesma ordem da operação de saída.
CREATE PROCEDURE sp_devolver(IN p_id BIGINT UNSIGNED, OUT p_multa DECIMAL(10,2))
SQL SECURITY DEFINER
BEGIN
    DECLARE v_exemplar INT UNSIGNED DEFAULT NULL;
    DECLARE v_estado VARCHAR(20) DEFAULT NULL;
    DECLARE v_prevista DATE DEFAULT NULL;
    DECLARE v_devolucao DATE DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    SELECT exemplar_id INTO v_exemplar FROM emprestimo WHERE id=p_id;
    IF v_exemplar IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Empréstimo inexistente'; END IF;
    SELECT estado INTO v_estado FROM exemplar WHERE id=v_exemplar FOR UPDATE;
    SELECT data_prevista,data_devolucao INTO v_prevista,v_devolucao FROM emprestimo WHERE id=p_id FOR UPDATE;
    IF v_prevista IS NULL OR v_devolucao IS NOT NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Empréstimo inexistente ou já devolvido'; END IF;
    IF v_estado<>'EMPRESTADO' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Estado do exemplar inconsistente'; END IF;
    SET p_multa=fn_calcular_multa(v_prevista,CURRENT_DATE);
    UPDATE emprestimo SET data_devolucao=CURRENT_DATE,valor_multa=p_multa WHERE id=p_id;
    UPDATE exemplar SET estado='DISPONIVEL' WHERE id=v_exemplar;
    COMMIT;
END$$
DELIMITER ;
