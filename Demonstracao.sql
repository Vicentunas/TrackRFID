-- TrackRFID | Apenas leitura. Executar na ligação local do MySQL Workbench.
SELECT e.code AS codigo, e.name AS equipamento, c.name AS categoria,
       e.status AS estado_operacional,
       CASE WHEN e.status <> 'Disponível' THEN e.status
            WHEN EXISTS (SELECT 1 FROM TrackRFID.Loans AS l
                         WHERE l.equipment_id = e.id AND l.status IN ('Ativo','Atrasado'))
            THEN 'Emprestado' ELSE 'Disponível' END AS disponibilidade
FROM TrackRFID.Equipment AS e
JOIN TrackRFID.Categories AS c ON c.id = e.category_id
ORDER BY c.name, e.code;

SELECT COUNT(*) AS emprestimos_em_aberto
FROM TrackRFID.Loans WHERE status IN ('Ativo','Atrasado');
