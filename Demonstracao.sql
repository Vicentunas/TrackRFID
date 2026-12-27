-- TrackRFID | Consultas de demonstração da versão consolidada (apenas leitura).
-- Executar apenas após instalar a versão final ou aplicar as migrações 01 e 02.
-- Selecionar TrackRFID ou TrackRFID_Test no Workbench antes de executar.
SELECT code AS codigo, name AS equipamento, category_name AS categoria,
       operational_status AS estado_operacional, availability AS disponibilidade,
       can_loan AS pode_emprestar
FROM vw_equipment_availability
ORDER BY category_name, code;

SELECT COUNT(*) AS emprestimos_em_aberto
FROM Loans WHERE status = 'Ativo';

SELECT loan_id, equipment_code AS codigo, collaborator_name AS colaborador,
       loan_date AS emprestimo, expected_return AS prazo, return_date AS devolucao,
       loan_status AS estado, returned_late AS devolvido_com_atraso,
       equipment_condition AS condicao
FROM vw_loan_history
ORDER BY loan_date DESC, loan_id DESC;
