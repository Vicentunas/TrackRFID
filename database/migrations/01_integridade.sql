-- PROPOSTA DE MIGRAÇÃO 01 | MySQL 8.4.7 | NÃO EXECUTAR NA BASE REAL AINDA.
-- Pressupõe o esquema publicado em TrackRFID.sql em 16/12/2026.
-- Este script NÃO cria, apaga ou escolhe uma base de dados.
-- Antes de executar numa cópia, selecionar a base e definir as duas variáveis:
-- SET @role_policy = 'inactive_collaborator'; -- ou 'administrator', 'active_collaborator'
-- SET @one_active_card = 1;                   -- ou 0
-- DDL faz commit implícito no MySQL: cópia de segurança obrigatória.
-- Executar uma única vez, parando no primeiro erro.

DELIMITER $$
CREATE PROCEDURE trackrfid_migrate_01()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    IF DATABASE() IS NULL OR @role_policy IS NULL
       OR @role_policy NOT IN ('inactive_collaborator','administrator','active_collaborator')
       OR @one_active_card IS NULL OR @one_active_card NOT IN (0,1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Selecionar esquema e confirmar as duas politicas antes de migrar.';
    END IF;

    -- Verificações prévias: não corrigir silenciosamente histórico inconsistente.
    IF EXISTS (SELECT 1 FROM Loans WHERE expected_return <= loan_date)
       OR EXISTS (SELECT 1 FROM Returns r JOIN Loans l ON l.id = r.loan_id
                  WHERE r.return_date < l.loan_date)
       OR EXISTS (SELECT 1 FROM Loans l LEFT JOIN Returns r ON r.loan_id = l.id
                  WHERE (l.status = 'Devolvido' AND r.id IS NULL)
                     OR (l.status <> 'Devolvido' AND r.id IS NOT NULL)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Existem datas ou devolucoes inconsistentes: verificar diagnostico.';
    END IF;
    IF EXISTS (SELECT equipment_id FROM Loans WHERE status IN ('Ativo','Atrasado')
               GROUP BY equipment_id HAVING COUNT(*) > 1) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Existem emprestimos simultaneos: resolver antes da migracao.';
    END IF;
    IF @one_active_card = 1 AND EXISTS (
        SELECT user_id FROM RFIDCards WHERE active = 1
        GROUP BY user_id HAVING COUNT(*) > 1
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Existem utilizadores com varios cartoes ativos.';
    END IF;
    IF EXISTS (
        SELECT 1 FROM RFIDCards c JOIN Users u ON u.id = c.user_id
        WHERE (CHAR_LENGTH(c.uid) NOT IN (8,14,20)
               OR REGEXP_LIKE(UPPER(c.uid), '[^0-9A-F]', 'c'))
          AND NOT (c.uid = 'E5F6G7H8' AND u.employee_number = 'EMP004')
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Existem UID invalidos alem do exemplo ficticio conhecido.';
    END IF;
    IF EXISTS (SELECT 1 FROM RFIDCards c JOIN Users u ON u.id = c.user_id
               WHERE c.uid = 'E5F6G7H8' AND u.employee_number = 'EMP004')
       AND EXISTS (SELECT 1 FROM RFIDCards WHERE uid = 'E5F607A8') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'O UID ficticio de substituicao ja existe.';
    END IF;
    IF EXISTS (SELECT 1 FROM Users WHERE active NOT IN (0,1))
       OR EXISTS (SELECT 1 FROM RFIDCards WHERE active NOT IN (0,1)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Existem valores active diferentes de 0 ou 1.';
    END IF;

    START TRANSACTION;
    -- Apenas o UID de teste conhecido; nunca substituir UID reais automaticamente.
    UPDATE RFIDCards c JOIN Users u ON u.id = c.user_id
    SET c.uid = 'E5F607A8'
    WHERE c.uid = 'E5F6G7H8' AND u.employee_number = 'EMP004';
    UPDATE RFIDCards SET uid = UPPER(uid) WHERE BINARY uid <> BINARY UPPER(uid);

    -- Política explícita. A recomendação não aumenta privilégios.
    UPDATE Users SET
        active = CASE WHEN @role_policy = 'inactive_collaborator' THEN 0
                      ELSE active END,
        role = CASE WHEN @role_policy = 'administrator' THEN 'Administrador' ELSE 'Colaborador' END
    WHERE role = 'Operador';

    -- Atrasado passa a ser calculado nas consultas e não guardado.
    UPDATE Loans SET status = 'Ativo' WHERE status = 'Atrasado';
    COMMIT;

    ALTER TABLE Users
        MODIFY role ENUM('Administrador','Colaborador') NOT NULL DEFAULT 'Colaborador',
        ADD CONSTRAINT ck_users_active CHECK (active IN (0,1));

    ALTER TABLE RFIDCards
        ADD CONSTRAINT ck_rfid_active CHECK (active IN (0,1)),
        ADD CONSTRAINT ck_rfid_uid_hex CHECK (
            CHAR_LENGTH(uid) IN (8,14,20) AND NOT REGEXP_LIKE(uid, '[^0-9A-F]', 'c')
        );
    IF @one_active_card = 1 THEN
        ALTER TABLE RFIDCards
            ADD COLUMN active_user_id INT GENERATED ALWAYS AS
                (CASE WHEN active = 1 THEN user_id ELSE NULL END) STORED,
            ADD UNIQUE KEY uq_rfid_one_active_per_user (active_user_id);
    END IF;

    -- Separar a renomeação de coluna FK das alterações que requerem COPY.
    ALTER TABLE Loans RENAME COLUMN operator_id TO registered_by_user_id,
        ALGORITHM=INPLACE;

    ALTER TABLE Loans
        MODIFY registered_by_user_id INT NULL COMMENT 'Administrador que registou; NULL no autoemprestimo',
        MODIFY status ENUM('Ativo','Devolvido') NOT NULL DEFAULT 'Ativo',
        ADD CONSTRAINT ck_loan_due_after_start CHECK (expected_return > loan_date),
        ADD COLUMN open_equipment_id INT GENERATED ALWAYS AS
            (CASE WHEN status = 'Ativo' THEN equipment_id ELSE NULL END) STORED,
        ADD UNIQUE KEY uq_loans_one_open_per_equipment (open_equipment_id);

    ALTER TABLE Returns RENAME COLUMN operator_id TO received_by_user_id,
        ALGORITHM=INPLACE;
    ALTER TABLE Returns
        MODIFY received_by_user_id INT NOT NULL COMMENT 'Utilizador que confirmou a rececao (administrador nos novos registos)';
END$$
DELIMITER ;

CALL trackrfid_migrate_01();
DROP PROCEDURE trackrfid_migrate_01;
