# TrackRFID — Plano de migração da base de dados

## Situação (17/12/2026)

- MySQL 8.4.7 confirmado pela captura do Workbench.
- Seis tabelas confirmadas. O conteúdo completo do esquema local ainda necessita de confirmação: as células SHOW CREATE TABLE aparecem truncadas nas capturas.
- Referência técnica: TrackRFID.sql disponível na branch main do GitHub em 16/12/2026.
- Decisão confirmada pelo autor: apenas Administrador e Colaborador como perfis.
- Decisões confirmadas pelo autor: Carlos (EMP002) passa a Colaborador e mantém-se ativo; cada colaborador tem apenas um cartão ativo, preservando cartões antigos inativos.
- Nenhuma alteração foi aplicada à base real nem publicada no GitHub.

## Ficheiros preparados

| Ficheiro | Finalidade | Modifica dados? |
|---|---|---|
| 00_verificacao.sql | Diagnóstico de versão, estrutura, índices, registos e inconsistências | Não |
| 01_integridade.sql | Perfis, UID, restrições, cardinalidade e estados | Sim |
| 02_operacoes.sql | Duas vistas de consulta e dois procedimentos transacionais | Cria objetos |

O ficheiro original TrackRFID.sql é preservado. As migrações 01 e 02 destinam-se a ser aplicadas uma só vez, por ordem, após validação e aprovação. Não correr de novo o esquema inicial sobre a base existente.

## Alterações da migração 01

1. Converter o perfil Operador em Colaborador, preservando o estado de ativação existente, os IDs e relações de histórico. Carlos (EMP002) encontra-se ativo nos dados fictícios publicados, conforme a decisão do autor.
2. Corrigir apenas o exemplo UID fictício inválido E5F6G7H8 associado a EMP004 para E5F607A8, caso exista e não colida com outro UID, e uniformizar UID hexadecimais em maiúsculas.
3. Garantir valores booleanos válidos e UID hexadecimais com 8, 14 ou 20 caracteres.
4. Opcionalmente impedir mais que um cartão ativo por utilizador. Os cartões inativos continuam a existir.
5. Converter Atrasado em Ativo. O atraso passa a ser calculado na consulta.
6. Impedir vários empréstimos em aberto para o mesmo equipamento através da coluna gerada open_equipment_id e do seu índice UNIQUE. Empréstimos encerrados têm NULL nessa coluna e não conflituam.
7. Garantir expected_return > loan_date.
8. Renomear operator_id para registered_by_user_id em Loans e received_by_user_id em Returns. Os vínculos históricos são preservados.

## Alterações da migração 02

- vw_equipment_availability: apresenta disponibilidade real e condição operacional.
- vw_loan_history: apresenta movimentos, atrasos e devoluções fora do prazo.
- sp_create_loan: verifica colaborador, administrador (quando aplicável), disponibilidade, prazo e empréstimos em aberto; confirma o registo numa transação.
- sp_return_loan: exige administrador ativo, encerra o empréstimo e regista a devolução e condição numa transação.
- A devolução danificada bloqueia o equipamento; a que necessita manutenção marca-o como tal.
- Uma devolução em bom estado não anula um bloqueio operacional independente já existente.

As operações pressupõem que a aplicação autentica a identidade e aplica permissões. O ID de um utilizador ou o UID, por si sós, não são prova da sua identidade. As restrições UNIQUE/CHECK protegem diretamente a base; regras entre tabelas são aplicadas pelos procedimentos. Futuramente, configurar um utilizador MySQL próprio com os privilégios mínimos e impedir que a aplicação escreva diretamente em Loans/Returns. Os procedimentos devem ser chamados sem uma transação externa, pois gerem a sua própria transação. Não há triggers, nem tabelas adicionais.

## Procedimento de aprovação

1. Agora, executar apenas 00_verificacao.sql no Workbench e inspecionar os resultados. Não enviar credenciais ou dados pessoais.
2. Confirmar que os registos reais correspondem às políticas aprovadas e resolver eventuais anomalias detetadas. Não se aplica automaticamente uma política a utilizadores reais ainda não inspecionados.
3. Fazer exportação lógica da base através de Server > Data Export no MySQL Workbench, selecionando estrutura e dados. Guardar o dump localmente fora do GitHub.
4. Verificar a restauração numa base de teste. As migrações mutáveis não incluem USE: confirmar que o esquema escolhido é a cópia e não TrackRFID.
5. Depois da aprovação, definir as variáveis de política na mesma sessão e testar a migração 01: SET @role_policy = 'active_collaborator'; SET @one_active_card = 1;. A segunda migração depende da primeira. Não executar agora na base real.
6. Validar resultados, testar movimentos, rever permissões e só depois considerar aplicar na base real.

MySQL DDL pode fazer commit implícito. Se uma alteração falhar, não continuar indiscriminadamente nem rerun os scripts; inspecionar o resultado e recuperar a cópia de teste. A cópia de segurança não deve ser publicada no repositório.

## Testes técnicos realizados

Os scripts 01 e 02 foram executados com sucesso numa instância MySQL 8.4.7 isolada, inicializada exclusivamente com o esquema e os dados fictícios publicados. Foram verificadas 35 condições, incluindo a preservação das seis tabelas, validação do UID, empréstimos duplicados, datas inválidas, utilizadores sem permissão, prazo de 48 horas, devoluções duplicadas, disponibilidade, danos, manutenção e atrasos. A política final testada foi converter Operador em Colaborador mantendo o estado de ativação e permitir um cartão ativo por utilizador. A instância de teste foi encerrada. Estes testes não substituem a validação do esquema real, não incluíram concorrência efetiva entre vários clientes e não confirmam a integração com C# ou RFID.

## Estrutura sugerida no repositório

```text
README.md
TrackRFID.sql
database/
  migrations/
    00_verificacao.sql
    01_integridade.sql
    02_operacoes.sql
  MIGRACOES.md
TrackRFID/
  TrackRFID.slnx
```

Mensagem de commit, após revisão: `docs: documentar projeto e preparar migrações da base de dados`.
