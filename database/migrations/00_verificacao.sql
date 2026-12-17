-- TrackRFID | Diagnóstico somente de leitura.
-- Executar no MySQL Workbench com a base TrackRFID selecionada.
USE TrackRFID;

SELECT VERSION() AS mysql_version, DATABASE() AS selected_schema,
       @@sql_mode AS sql_mode, @@lower_case_table_names AS lower_case_table_names;

SELECT TABLE_NAME, ENGINE FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

SELECT 'Users' AS tabela, COUNT(*) AS registos FROM Users
UNION ALL SELECT 'RFIDCards', COUNT(*) FROM RFIDCards
UNION ALL SELECT 'Categories', COUNT(*) FROM Categories
UNION ALL SELECT 'Equipment', COUNT(*) FROM Equipment
UNION ALL SELECT 'Loans', COUNT(*) FROM Loans
UNION ALL SELECT 'Returns', COUNT(*) FROM Returns;

SELECT role, active, COUNT(*) AS total
FROM Users GROUP BY role, active;

-- Todos estes resultados de anomalias devem estar vazios, exceto o UID
-- fictício inválido conhecido, a ser corrigido na migração após confirmação.
SELECT id, uid, user_id FROM RFIDCards
WHERE CHAR_LENGTH(uid) NOT IN (8,14,20) OR REGEXP_LIKE(uid, '[^0-9A-F]', 'c');

SELECT user_id, COUNT(*) AS active_cards FROM RFIDCards
WHERE active = 1 GROUP BY user_id HAVING COUNT(*) > 1;

SELECT equipment_id, COUNT(*) AS open_loans FROM Loans
WHERE status IN ('Ativo','Atrasado')
GROUP BY equipment_id HAVING COUNT(*) > 1;

SELECT l.id, l.status, r.id AS return_id
FROM Loans l LEFT JOIN Returns r ON r.loan_id = l.id
WHERE (l.status = 'Devolvido' AND r.id IS NULL)
   OR (l.status <> 'Devolvido' AND r.id IS NOT NULL);

SELECT id FROM Loans WHERE expected_return <= loan_date;
SELECT r.id FROM Returns r JOIN Loans l ON l.id = r.loan_id
WHERE r.return_date < l.loan_date;

SELECT l.id, e.status AS operational_status
FROM Loans l JOIN Equipment e ON e.id = l.equipment_id
WHERE l.status IN ('Ativo','Atrasado') AND e.status <> 'Disponível';

-- Definições completas, sem divulgar hashes de palavras-passe.
SELECT TABLE_NAME, COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE, COLUMN_DEFAULT
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
ORDER BY TABLE_NAME, ORDINAL_POSITION;

SELECT TABLE_NAME, INDEX_NAME, NON_UNIQUE, SEQ_IN_INDEX, COLUMN_NAME
FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE()
ORDER BY TABLE_NAME, INDEX_NAME, SEQ_IN_INDEX;
