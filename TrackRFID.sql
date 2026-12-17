-- TrackRFID - schema inicial da base de dados (PAP)
-- ATENÇÃO:
-- 1) Cria a base TrackRFID. Não apaga nem altera a antiga smartstock_db.
-- 2) Script de instalação inicial: executar apenas numa base TrackRFID vazia (ou inexistente).
-- 3) Não contém DROP. Se as tabelas já existirem, o script para com erro 1050;
--    não o voltar a executar sobre dados existentes.
-- 4) Os utilizadores de teste não têm password_hash. Login ainda não está implementado.



USE `TrackRFID`;

-- Utilizadores administrativos, operadores e colaboradores RFID.
-- email/password_hash podem ser NULL para colaboradores sem login.
CREATE TABLE `Users` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(100) NOT NULL,
    `employee_number` VARCHAR(20) NOT NULL,
    `email` VARCHAR(100) NULL,
    `role` ENUM('Administrador', 'Operador', 'Colaborador') NOT NULL DEFAULT 'Colaborador',
    `password_hash` VARCHAR(255) NULL COMMENT 'Guardar apenas hash gerado pela aplicação; nunca texto simples',
    `active` BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_users_employee_number` (`employee_number`),
    UNIQUE KEY `uq_users_email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Um cartão tem UID único. Desativar cartões/utilizadores em vez de os apagar,
-- para preservar a relação com o histórico de empréstimos.
CREATE TABLE `RFIDCards` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `uid` VARCHAR(50) NOT NULL,
    `user_id` INT NOT NULL,
    `active` BOOLEAN NOT NULL DEFAULT TRUE,
    `assigned_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_rfidcards_uid` (`uid`),
    KEY `ix_rfidcards_user_id` (`user_id`),
    CONSTRAINT `fk_rfidcards_user`
        FOREIGN KEY (`user_id`) REFERENCES `Users` (`id`)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `Categories` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(50) NOT NULL,
    `description` TEXT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_categories_name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- status descreve a condição/disponibilidade operacional do equipamento.
-- 'Emprestado' é derivado da existência de um Loans ativo/atrasado, evitando duplicação.
CREATE TABLE `Equipment` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `code` VARCHAR(30) NOT NULL,
    `name` VARCHAR(100) NOT NULL,
    `category_id` INT NOT NULL,
    `status` ENUM('Disponível', 'Em manutenção', 'Indisponível') NOT NULL DEFAULT 'Disponível',
    `location` VARCHAR(100) NULL,
    `description` TEXT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_equipment_code` (`code`),
    KEY `ix_equipment_category_id` (`category_id`),
    CONSTRAINT `fk_equipment_category`
        FOREIGN KEY (`category_id`) REFERENCES `Categories` (`id`)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Cada registo representa exatamente um equipamento emprestado.
-- A aplicação deve impedir, numa transação, mais do que um empréstimo Ativo/Atrasado
-- para o mesmo equipamento.
CREATE TABLE `Loans` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `equipment_id` INT NOT NULL,
    `user_id` INT NOT NULL COMMENT 'Colaborador que recebeu o equipamento',
    `operator_id` INT NULL COMMENT 'Operador que registou; NULL se ainda não atribuído',
    `loan_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `expected_return` DATETIME NOT NULL COMMENT 'Prazo sugerido pela aplicação e editável antes de confirmar',
    `status` ENUM('Ativo', 'Devolvido', 'Atrasado') NOT NULL DEFAULT 'Ativo',
    PRIMARY KEY (`id`),
    KEY `ix_loans_equipment_status` (`equipment_id`, `status`),
    KEY `ix_loans_user_status` (`user_id`, `status`),
    KEY `ix_loans_operator_id` (`operator_id`),
    KEY `ix_loans_status_expected_return` (`status`, `expected_return`),
    CONSTRAINT `fk_loans_equipment`
        FOREIGN KEY (`equipment_id`) REFERENCES `Equipment` (`id`)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT `fk_loans_user`
        FOREIGN KEY (`user_id`) REFERENCES `Users` (`id`)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT `fk_loans_operator`
        FOREIGN KEY (`operator_id`) REFERENCES `Users` (`id`)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Um empréstimo pode ainda não ter devolução; quando devolvido, terá no máximo um registo.
CREATE TABLE `Returns` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `loan_id` INT NOT NULL,
    `operator_id` INT NOT NULL COMMENT 'Operador que confirmou a receção',
    `return_date` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `equipment_condition` ENUM('Bom estado', 'Danificado', 'Necessita manutenção') NOT NULL DEFAULT 'Bom estado',
    `observations` TEXT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_returns_loan_id` (`loan_id`),
    KEY `ix_returns_operator_id` (`operator_id`),
    CONSTRAINT `fk_returns_loan`
        FOREIGN KEY (`loan_id`) REFERENCES `Loans` (`id`)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT `fk_returns_operator`
        FOREIGN KEY (`operator_id`) REFERENCES `Users` (`id`)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dados fictícios de demonstração. Todos os utilizadores começam sem password_hash;
-- não usar estes registos para autenticação até existir implementação segura de hashing.
INSERT INTO `Users` (`name`, `employee_number`, `email`, `role`, `password_hash`) VALUES
('Admin Principal', 'EMP001', 'admin@example.com', 'Administrador', NULL),
('Carlos Operador', 'EMP002', 'operador@example.com', 'Operador', NULL),
('João Silva', 'EMP003', 'joao@example.com', 'Colaborador', NULL),
('Maria Santos', 'EMP004', 'maria@example.com', 'Colaborador', NULL);

INSERT INTO `RFIDCards` (`uid`, `user_id`) VALUES
('A1B2C3D4', (SELECT `id` FROM `Users` WHERE `employee_number` = 'EMP003')),
('E5F6G7H8', (SELECT `id` FROM `Users` WHERE `employee_number` = 'EMP004'));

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

-- Verificação de leitura: equipamentos e estado.
SELECT `code`, `name`, `status`
FROM `Equipment`
ORDER BY `code`;
