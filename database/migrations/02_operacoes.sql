-- PROPOSTA DE MIGRAÇÃO 02 | Executar apenas depois da migração 01 validada.
-- Selecionar primeiro a cópia da base. Não executar ainda na base real.
-- As consultas e procedimentos não criam tabelas adicionais.

CREATE VIEW vw_equipment_availability AS
SELECT e.id, e.code, e.name, e.category_id, c.name AS category_name,
       e.status AS operational_status, e.location, e.description,
       CASE WHEN e.status <> 'Disponível' THEN e.status
            WHEN l.id IS NOT NULL THEN 'Emprestado'
            ELSE 'Disponível' END AS availability,
       CASE WHEN e.status = 'Disponível' AND l.id IS NULL THEN 1 ELSE 0 END AS can_loan
FROM Equipment e JOIN Categories c ON c.id = e.category_id
LEFT JOIN Loans l ON l.open_equipment_id = e.id;

CREATE VIEW vw_loan_history AS
SELECT l.id AS loan_id, e.code AS equipment_code, e.name AS equipment_name,
       u.employee_number, u.name AS collaborator_name,
       l.loan_date, l.expected_return, r.return_date,
       CASE WHEN l.status = 'Devolvido' THEN 'Devolvido'
            WHEN l.expected_return < CURRENT_TIMESTAMP THEN 'Atrasado'
            ELSE 'Ativo' END AS loan_status,
       CASE WHEN r.id IS NULL THEN NULL
            WHEN r.return_date > l.expected_return THEN 1 ELSE 0 END AS returned_late,
       creator.name AS registered_by, receiver.name AS received_by,
       r.equipment_condition, r.observations
FROM Loans l JOIN Equipment e ON e.id = l.equipment_id
JOIN Users u ON u.id = l.user_id
LEFT JOIN Users creator ON creator.id = l.registered_by_user_id
LEFT JOIN Returns r ON r.loan_id = l.id
LEFT JOIN Users receiver ON receiver.id = r.received_by_user_id;

DELIMITER $$

-- A aplicação deve confirmar a identidade do colaborador antes da chamada.
-- NULL em p_registered_by: autoempréstimo do colaborador autenticado.
-- NULL em p_due: prazo predefinido de 48 horas a partir do registo.
CREATE PROCEDURE sp_create_loan(
    IN p_equipment_id INT,
    IN p_user_id INT,
    IN p_registered_by INT,
    IN p_due DATETIME
)
BEGIN
    DECLARE v_equipment_status VARCHAR(30) DEFAULT NULL;
    DECLARE v_role VARCHAR(30) DEFAULT NULL;
    DECLARE v_active BOOLEAN DEFAULT NULL;
    DECLARE v_loan_start DATETIME;
    DECLARE v_due DATETIME;
    DECLARE v_loan_id INT;
    DECLARE v_existing_loan INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    -- O mesmo equipamento é bloqueado durante empréstimo/devolução.
    SELECT status INTO v_equipment_status FROM Equipment
    WHERE id = p_equipment_id FOR UPDATE;
    IF v_equipment_status IS NULL OR v_equipment_status <> 'Disponível' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Equipamento inexistente ou indisponivel.';
    END IF;

    SELECT id INTO v_existing_loan FROM Loans
    WHERE open_equipment_id = p_equipment_id FOR UPDATE;
    IF v_existing_loan IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Equipamento ja emprestado.';
    END IF;

    SELECT role, active INTO v_role, v_active FROM Users
    WHERE id = p_user_id FOR UPDATE;
    IF v_role IS NULL OR v_role <> 'Colaborador' OR v_active <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Colaborador inexistente ou inativo.';
    END IF;

    IF p_registered_by IS NOT NULL THEN
        SET v_role = NULL;
        SET v_active = NULL;
        SELECT role, active INTO v_role, v_active FROM Users
        WHERE id = p_registered_by FOR UPDATE;
        IF v_role IS NULL OR v_role <> 'Administrador' OR v_active <> 1 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Registo administrativo requer administrador ativo.';
        END IF;
    END IF;

    SET v_loan_start = CURRENT_TIMESTAMP;
    SET v_due = COALESCE(p_due, DATE_ADD(v_loan_start, INTERVAL 48 HOUR));
    IF v_due <= v_loan_start THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Prazo de devolucao invalido.';
    END IF;
    INSERT INTO Loans (equipment_id, user_id, registered_by_user_id, loan_date, expected_return)
    VALUES (p_equipment_id, p_user_id, p_registered_by, v_loan_start, v_due);
    SET v_loan_id = LAST_INSERT_ID();
    COMMIT;
    SELECT v_loan_id AS loan_id, v_due AS expected_return;
END$$

CREATE PROCEDURE sp_return_loan(
    IN p_loan_id INT,
    IN p_admin_id INT,
    IN p_condition VARCHAR(30),
    IN p_observations TEXT
)
BEGIN
    DECLARE v_equipment_id INT DEFAULT NULL;
    DECLARE v_locked_equipment_id INT DEFAULT NULL;
    DECLARE v_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_role VARCHAR(30) DEFAULT NULL;
    DECLARE v_active BOOLEAN DEFAULT NULL;
    DECLARE v_loan_date DATETIME;
    DECLARE v_return_date DATETIME;
    DECLARE v_return_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    SELECT equipment_id INTO v_equipment_id FROM Loans WHERE id = p_loan_id;
    IF v_equipment_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Emprestimo inexistente.';
    END IF;
    SELECT id INTO v_locked_equipment_id FROM Equipment
    WHERE id = v_equipment_id FOR UPDATE;
    SELECT status, loan_date INTO v_status, v_loan_date FROM Loans
    WHERE id = p_loan_id AND equipment_id = v_equipment_id FOR UPDATE;
    IF v_status IS NULL OR v_status <> 'Ativo' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Emprestimo ja encerrado ou inexistente.';
    END IF;

    SELECT role, active INTO v_role, v_active FROM Users
    WHERE id = p_admin_id FOR UPDATE;
    IF v_role IS NULL OR v_role <> 'Administrador' OR v_active <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Devolucao requer administrador ativo.';
    END IF;

    IF p_condition IS NULL OR p_condition NOT IN ('Bom estado','Danificado','Necessita manutenção') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Condicao de devolucao invalida.';
    END IF;
    SET v_return_date = CURRENT_TIMESTAMP;
    IF v_return_date < v_loan_date THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Data de devolucao anterior ao emprestimo.';
    END IF;

    INSERT INTO Returns (loan_id, received_by_user_id, return_date, equipment_condition, observations)
    VALUES (p_loan_id, p_admin_id, v_return_date, p_condition, p_observations);
    SET v_return_id = LAST_INSERT_ID();
    UPDATE Loans SET status = 'Devolvido' WHERE id = p_loan_id;
    -- Uma devolução em bom estado não anula um bloqueio operacional independente.
    IF p_condition = 'Danificado' THEN
        UPDATE Equipment SET status = 'Indisponível' WHERE id = v_equipment_id;
    ELSEIF p_condition = 'Necessita manutenção' THEN
        UPDATE Equipment SET status = 'Em manutenção' WHERE id = v_equipment_id;
    END IF;
    COMMIT;
    SELECT v_return_id AS return_id, v_return_date AS return_date;
END$$

DELIMITER ;
