USE biblioteca_digital;
DELIMITER $$
CREATE TRIGGER trg_emprestimo_inserido AFTER INSERT ON emprestimo
FOR EACH ROW
BEGIN
    INSERT INTO auditoria_emprestimo(emprestimo_id,evento,usuario_sql)
    VALUES(NEW.id,'EMPRESTIMO',USER());
END$$
CREATE TRIGGER trg_emprestimo_validar BEFORE UPDATE ON emprestimo
FOR EACH ROW
BEGIN
    IF NEW.id<>OLD.id OR NEW.exemplar_id<>OLD.exemplar_id OR NEW.leitor_id<>OLD.leitor_id OR NEW.data_emprestimo<>OLD.data_emprestimo OR NEW.data_prevista<>OLD.data_prevista THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Dados originais do empréstimo não podem ser alterados';
    END IF;
    IF OLD.data_devolucao IS NOT NULL AND (NOT (NEW.data_devolucao <=> OLD.data_devolucao) OR NEW.valor_multa<>OLD.valor_multa) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Empréstimo encerrado não pode ser reaberto ou alterado';
    END IF;
    IF NEW.data_devolucao IS NOT NULL AND NEW.valor_multa<>fn_calcular_multa(NEW.data_prevista,NEW.data_devolucao) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Multa incompatível com o atraso';
    END IF;
END$$
CREATE TRIGGER trg_emprestimo_devolvido AFTER UPDATE ON emprestimo
FOR EACH ROW
BEGIN
    IF OLD.data_devolucao IS NULL AND NEW.data_devolucao IS NOT NULL THEN
        INSERT INTO auditoria_emprestimo(emprestimo_id,evento,usuario_sql)
        VALUES(NEW.id,'DEVOLUCAO',USER());
    END IF;
END$$
DELIMITER ;
