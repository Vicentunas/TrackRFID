-- TrackRFID | Esquema consolidado para NOVAS instalações (MySQL 8.4.7).
-- Executar apenas numa instância/base de dados nova. NUNCA sobre base existente.
-- Para uma base existente, usar as migrações versionadas após backup e validação.
-- Não contém DROP; os dados nesta instalação são exclusivamente fictícios.
-- As seis tabelas são criadas antes de inserir os exemplos. Passwords: NULL.
SET NAMES utf8mb4;
CREATE DATABASE `TrackRFID` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `TrackRFID`;


CREATE TABLE `Users` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `employee_number` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `role` enum('Administrador','Colaborador') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Colaborador',
  `password_hash` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Guardar apenas hash gerado pela aplicação; nunca texto simples',
  `active` tinyint(1) NOT NULL DEFAULT '1',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_employee_number` (`employee_number`),
  UNIQUE KEY `uq_users_email` (`email`),
  CONSTRAINT `ck_users_active` CHECK ((`active` in (0,1)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `RFIDCards` (
  `id` int NOT NULL AUTO_INCREMENT,
  `uid` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` int NOT NULL,
  `active` tinyint(1) NOT NULL DEFAULT '1',
  `assigned_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `active_user_id` int GENERATED ALWAYS AS ((case when (`active` = 1) then `user_id` else NULL end)) STORED,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_rfidcards_uid` (`uid`),
  UNIQUE KEY `uq_rfid_one_active_per_user` (`active_user_id`),
  KEY `ix_rfidcards_user_id` (`user_id`),
  CONSTRAINT `fk_rfidcards_user` FOREIGN KEY (`user_id`) REFERENCES `Users` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `ck_rfid_active` CHECK ((`active` in (0,1))),
  CONSTRAINT `ck_rfid_uid_hex` CHECK (((char_length(`uid`) in (8,14,20)) and (not(regexp_like(`uid`,_utf8mb4'[^0-9A-F]',_utf8mb4'c')))))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `Categories` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_categories_name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `Equipment` (
  `id` int NOT NULL AUTO_INCREMENT,
  `code` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `category_id` int NOT NULL,
  `status` enum('Disponível','Em manutenção','Indisponível') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Disponível',
  `location` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `description` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_equipment_code` (`code`),
  KEY `ix_equipment_category_id` (`category_id`),
  CONSTRAINT `fk_equipment_category` FOREIGN KEY (`category_id`) REFERENCES `Categories` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `Loans` (
  `id` int NOT NULL AUTO_INCREMENT,
  `equipment_id` int NOT NULL,
  `user_id` int NOT NULL COMMENT 'Colaborador que recebeu o equipamento',
  `registered_by_user_id` int DEFAULT NULL COMMENT 'Administrador que registou; NULL no autoemprestimo',
  `loan_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `expected_return` datetime NOT NULL COMMENT 'Prazo sugerido pela aplicação e editável antes de confirmar',
  `status` enum('Ativo','Devolvido') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Ativo',
  `open_equipment_id` int GENERATED ALWAYS AS ((case when (`status` = _utf8mb4'Ativo') then `equipment_id` else NULL end)) STORED,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_loans_one_open_per_equipment` (`open_equipment_id`),
  KEY `ix_loans_equipment_status` (`equipment_id`,`status`),
  KEY `ix_loans_user_status` (`user_id`,`status`),
  KEY `ix_loans_operator_id` (`registered_by_user_id`),
  KEY `ix_loans_status_expected_return` (`status`,`expected_return`),
  CONSTRAINT `fk_loans_equipment` FOREIGN KEY (`equipment_id`) REFERENCES `Equipment` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `fk_loans_operator` FOREIGN KEY (`registered_by_user_id`) REFERENCES `Users` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `fk_loans_user` FOREIGN KEY (`user_id`) REFERENCES `Users` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `ck_loan_due_after_start` CHECK ((`expected_return` > `loan_date`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `Returns` (
  `id` int NOT NULL AUTO_INCREMENT,
  `loan_id` int NOT NULL,
  `received_by_user_id` int NOT NULL COMMENT 'Utilizador que confirmou a rececao (administrador nos novos registos)',
  `return_date` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `equipment_condition` enum('Bom estado','Danificado','Necessita manutenção') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Bom estado',
  `observations` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_returns_loan_id` (`loan_id`),
  KEY `ix_returns_operator_id` (`received_by_user_id`),
  CONSTRAINT `fk_returns_loan` FOREIGN KEY (`loan_id`) REFERENCES `Loans` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `fk_returns_operator` FOREIGN KEY (`received_by_user_id`) REFERENCES `Users` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dados fictícios de demonstração.
INSERT INTO `Users` (`name`, `employee_number`, `email`, `role`, `password_hash`) VALUES
('Admin Principal', 'EMP001', 'admin@example.com', 'Administrador', NULL),
('Carlos Operador', 'EMP002', 'operador@example.com', 'Colaborador', NULL),
('João Silva', 'EMP003', 'joao@example.com', 'Colaborador', NULL),
('Maria Santos', 'EMP004', 'maria@example.com', 'Colaborador', NULL);

INSERT INTO `RFIDCards` (`uid`, `user_id`) VALUES
('A1B2C3D4', (SELECT `id` FROM `Users` WHERE `employee_number` = 'EMP003')),
('E5F607A8', (SELECT `id` FROM `Users` WHERE `employee_number` = 'EMP004'));

INSERT INTO `Categories` (`name`, `description`) VALUES
('Câmaras', 'Câmaras de vídeo, cinema e fotografia'),
('Áudio', 'Microfones, gravadores e mesas de mistura'),
('Iluminação', 'Focos LED, softboxes e refletores'),
('Acessórios', 'Tripés, baterias, cartões de memória e cabos');

INSERT INTO `Equipment` (`code`, `name`, `category_id`, `status`, `location`, `description`) VALUES
('CAM-001', 'Sony FX3 Cinema Line', (SELECT `id` FROM `Categories` WHERE `name` = 'Câmaras'), 'Disponível', 'Armário A1', 'Câmara Full-Frame 4K'),
('CAM-002', 'Canon EOS R6 Mark II', (SELECT `id` FROM `Categories` WHERE `name` = 'Câmaras'), 'Disponível', 'Armário A1', 'Corpo mirrorless + lente 24-70mm'),
('AUD-001', 'Kit Microfone Sem Fios Rode', (SELECT `id` FROM `Categories` WHERE `name` = 'Áudio'), 'Disponível', 'Gaveta B2', '2 transmissores + 1 recetor'),
('ILU-001', 'Foco LED Aputure 120d II', (SELECT `id` FROM `Categories` WHERE `name` = 'Iluminação'), 'Em manutenção', 'Bancada Técnica', 'A aguardar cabo de alimentação'),
('ACE-001', 'Tripé Manfrotto Carbono', (SELECT `id` FROM `Categories` WHERE `name` = 'Acessórios'), 'Disponível', 'Suporte Parede', 'Cabeça fluida para vídeo');

-- Vistas e procedimentos.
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
