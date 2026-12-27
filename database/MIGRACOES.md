# TrackRFID — Migrações e integridade

## Estado em 27/12/2026

O backup local de 17/12 foi restaurado numa instância MySQL 8.4.7 independente. As duas migrações foram executadas nessa cópia, e o esquema consolidado foi instalado de raiz noutra base da mesma instância isolada. Os 73 testes passaram. Após confirmação do autor, a base local principal foi migrada em 27/12, com backup atualizado e verificação final sem anomalias: seis tabelas, sete FKs, duas vistas, dois procedimentos e todos os registos preservados. Não voltar a executar as migrações nesta base já migrada.

## Procedimento

1. Verificar a instância e o esquema principal com `00_verificacao.sql`, confirmar dados e anomalias. Se já migrado, não voltar a executar 01/02.
2. Fazer um backup atualizado fora do GitHub e verificar se está completo. O dump pode conter DROP TABLE: nunca importar para a base principal durante os testes.
3. Restaurar numa base de testes independente e confirmar que a cópia contém as seis tabelas esperadas.
4. Selecionar explicitamente o esquema de teste. Os scripts 01 e 02 não contêm USE; confirmar o resultado de SELECT DATABASE().
5. Na mesma sessão definir as políticas aprovadas:

```sql
SET @role_policy = 'active_collaborator';
SET @one_active_card = 1;
```

6. Executar uma vez `01_integridade.sql`. Parar imediatamente em caso de erro; o DDL MySQL pode fazer commit implícito.
7. Só após sucesso executar `02_operacoes.sql`. Confirmar com `database/tests/validacao_final.sql`.
8. Testar movimentos e concorrência; só então considerar aplicar à base principal, após autorização.

Para instalações novas, usar o `TrackRFID.sql` consolidado, sem executar as migrações antigas.

## Decisões e efeitos

- Apenas Administrador e Colaborador. Carlos (EMP002) torna-se Colaborador e mantém-se ativo.
- UID de teste E5F6G7H8 corrigido para E5F607A8; validar UID hexadecimais em maiúsculas com 8, 14 ou 20 caracteres.
- Coluna gerada active_user_id e índice UNIQUE: um cartão ativo por utilizador; vários cartões inativos permitidos.
- Coluna gerada open_equipment_id e índice UNIQUE: um empréstimo em aberto por equipamento; empréstimos encerrados permanecem no histórico.
- CHECK garante prazo superior à data de empréstimo. Atrasado calcula-se na vista em vez de ser persistido.
- Loans.registered_by_user_id identifica quem regista (NULL no autoempréstimo); Returns.received_by_user_id identifica quem confirma. Alguns nomes internos de índices/FKs ainda contêm operator por compatibilidade histórica, mas não existe perfil Operador.
- sp_create_loan valida equipamento disponível e utilizadores ativos; utiliza transação e prazo de 48 h se não for fornecido.
- sp_return_loan exige administrador ativo; regista devolução, encerra empréstimo e trata danos/manutenção na mesma transação. Bom estado não anula um bloqueio operacional independente.

Os procedimentos aplicam regras cruzadas entre tabelas. A aplicação deve verificar a identidade e permissões e não escrever diretamente em Loans/Returns. A configuração de uma conta de serviço com privilégios mínimos e a gestão de hashes fazem parte da fase C#; não publicar/solicitar segredos.

## Evidência

Consultar [tests/resultados.md](tests/resultados.md). Os testes funcionais usaram dados fictícios em bases isoladas; posteriormente a base principal foi migrada de forma controlada e validada com consultas de leitura. A criação do projeto WPF, autenticação e hardware continuam por implementar.
