-- TrackRFID | Verificação pós-migração (APENAS LEITURA).
-- Selecionar TrackRFID ou TrackRFID_Test; não altera dados.
SELECT VERSION() AS mysql_version, DATABASE() AS selected_schema;

SELECT 'tabelas' AS objeto, COUNT(*) AS total FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE'
UNION ALL SELECT 'vistas', COUNT(*) FROM information_schema.VIEWS
WHERE TABLE_SCHEMA = DATABASE()
UNION ALL SELECT 'procedimentos', COUNT(*) FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA = DATABASE() AND ROUTINE_TYPE = 'PROCEDURE'
UNION ALL SELECT 'chaves estrangeiras', COUNT(*)
FROM information_schema.REFERENTIAL_CONSTRAINTS WHERE CONSTRAINT_SCHEMA = DATABASE();

SELECT 'Users' AS tabela, COUNT(*) AS registos FROM Users
UNION ALL SELECT 'RFIDCards', COUNT(*) FROM RFIDCards
UNION ALL SELECT 'Categories', COUNT(*) FROM Categories
UNION ALL SELECT 'Equipment', COUNT(*) FROM Equipment
UNION ALL SELECT 'Loans', COUNT(*) FROM Loans
UNION ALL SELECT 'Returns', COUNT(*) FROM Returns;

SELECT role, active, COUNT(*) AS total FROM Users GROUP BY role, active;
SELECT TABLE_NAME, COLUMN_NAME, COLUMN_TYPE, EXTRA
FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()
AND COLUMN_NAME IN ('role','status','registered_by_user_id','received_by_user_id','active_user_id','open_equipment_id')
ORDER BY TABLE_NAME, COLUMN_NAME;

-- Todos estes contadores de inconsistências devem ser 0.
SELECT 'UID invalidos' AS verificacao, COUNT(*) AS anomalias FROM RFIDCards
WHERE CHAR_LENGTH(uid) NOT IN (8,14,20) OR REGEXP_LIKE(uid,'[^0-9A-F]','c')
UNION ALL SELECT 'utilizadores com cartoes ativos duplicados', COUNT(*) FROM (
    SELECT user_id FROM RFIDCards WHERE active=1 GROUP BY user_id HAVING COUNT(*) > 1
) AS t
UNION ALL SELECT 'equipamentos com emprestimos abertos duplicados', COUNT(*) FROM (
    SELECT equipment_id FROM Loans WHERE status='Ativo' GROUP BY equipment_id HAVING COUNT(*) > 1
) AS t
UNION ALL SELECT 'emprestimos com prazo invalido', COUNT(*) FROM Loans WHERE expected_return <= loan_date
UNION ALL SELECT 'emprestimos e devolucoes incoerentes', COUNT(*) FROM Loans l
LEFT JOIN Returns r ON r.loan_id=l.id
WHERE (l.status='Devolvido' AND r.id IS NULL) OR (l.status='Ativo' AND r.id IS NOT NULL)
UNION ALL SELECT 'devolucoes anteriores ao emprestimo', COUNT(*) FROM Returns r
JOIN Loans l ON l.id=r.loan_id WHERE r.return_date < l.loan_date;

SELECT code, name, category_name, operational_status, availability, can_loan
FROM vw_equipment_availability ORDER BY code;
SELECT loan_id, equipment_code, loan_status, returned_late
FROM vw_loan_history ORDER BY loan_id;
