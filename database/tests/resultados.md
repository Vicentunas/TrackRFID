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

Não foram testados autenticação real, privilégios da futura conta da aplicação, hardware ou integração WPF. Os testes funcionais e de concorrência foram executados apenas nas bases isoladas.

## Migração e verificação da base principal — 27/12/2026

Após confirmação explícita, foi verificada a instância MySQL 8.4.7 principal. O backup atualizado, concluído imediatamente antes da migração, apresentou DDL e dados idênticos ao backup previamente testado. As migrações 01 e 02 foram executadas por ordem com sucesso.

| Verificação de leitura pós-migração | Resultado |
|---|---|
| Registos | 4 utilizadores, 2 cartões, 4 categorias, 5 equipamentos, 0 empréstimos, 0 devoluções (preservados). |
| Perfis | Administrador e Colaborador; EMP002 ativo como Colaborador. |
| Esquema | 6 tabelas, 7 FKs, 2 vistas, 2 procedimentos; colunas geradas/renomeadas e dois índices únicos verificados. |
| Disponibilidade | 4 equipamentos disponíveis; 1 em manutenção. |
| UID fictício | E5F607A8, conforme migração. |
| Contadores de anomalias | 0 em cada uma das 6 verificações. |
| Demonstração | Consultas executadas sem erros; nenhum movimento de teste inserido na base principal. |

As cópias de segurança foram guardadas localmente, fora do repositório. A base principal está migrada; não reexecutar os scripts 01 e 02 sobre ela.
