# Testes da base de dados — 27/12/2026

**Resultado: 73 de 73 verificações aprovadas**, executadas numa instância independente MySQL Community 8.4.7, encerrada após os testes.

## Ambientes

1. Cópia restaurada do backup local de 17/12/2026: 4 Users, 2 RFIDCards, 4 Categories, 5 Equipment, 0 Loans e 0 Returns. Aplicadas as migrações 01 e 02 com a política active_collaborator e um cartão ativo por pessoa.
2. Instalação nova com o TrackRFID.sql consolidado, numa segunda base na mesma instância isolada.

Foram confirmadas estruturas equivalentes (colunas, tipos, valores por defeito, colunas geradas, índices e restrições) entre as duas bases. Nenhuma base do servidor MySQL principal foi modificada por estes testes.

| Área | Verificações |
|---|---|
| Estrutura | Seis tabelas, sete FKs, duas vistas, dois procedimentos, igualdade de metadados. |
| Utilizadores/cartões | Conversão de Carlos sem aumento de privilégios; UID corrigido; UID inválido e com quebra de linha rejeitados; segundo cartão ativo rejeitado; cartão histórico aceite. |
| Empréstimo | Prazo de 48 h; disponibilidade derivada; duplicado rejeitado pelo procedimento e INSERT direto; unidades inexistentes ou em manutenção bloqueadas; utilizadores inativos, prazos e permissões inválidos rejeitados. |
| Devolução | Rejeição de colaborador, condição inválida e segunda devolução; libertação de unidade apta; dano e manutenção bloqueiam novos empréstimos. |
| Histórico | Atrasado calculado na consulta; devolução tardia registada; empréstimos encerrados coerentes com devoluções. |
| Concorrência | Duas ligações MySQL independentes lançaram pedidos simultâneos para a mesma unidade em ambos os ambientes: uma única operação teve sucesso e existe apenas um empréstimo ativo. |

Para confirmar o estado de uma base migrada sem modificar dados, executar validacao_final.sql com o esquema selecionado.

## Limites

Não foram testados autenticação real, privilégios da futura conta da aplicação, hardware, integração WPF ou a atual base principal do projeto. A instalação e os testes isolados não são autorização automática para alterar a base principal.
