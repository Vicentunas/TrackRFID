# TrackRFID

Aplicação desktop para gestão de empréstimos e devoluções de equipamentos audiovisuais numa empresa fictícia. Projeto individual desenvolvido no âmbito da Prova de Aptidão Profissional (PAP).

## Objetivos

- Organizar equipamentos por categoria e consultar a sua disponibilidade.
- Gerir colaboradores e cartões RFID.
- Registar empréstimos e devoluções, incluindo o estado do equipamento.
- Consultar o histórico de movimentações e identificar empréstimos atrasados.
- Identificar colaboradores através de um leitor RFID ligado a um ESP32.

## Perfis

| Perfil | Responsabilidades |
|---|---|
| Administrador | Gestão de colaboradores, cartões, categorias e equipamentos; registo e confirmação de movimentos; consulta do histórico. |
| Colaborador | Identificação através do cartão RFID, consulta de disponibilidade e registo dos seus próprios empréstimos. |

O prazo predefinido é de 48 horas, ajustável no formulário. Cada colaborador pode ter um único cartão ativo; os cartões antigos permanecem no histórico. O administrador confirma as devoluções.

## Tecnologias

| Componente | Tecnologia |
|---|---|
| Aplicação desktop | C#, WPF, XAML e MVVM |
| Base de dados | MySQL 8.4.7, MySqlConnector |
| Desenvolvimento | Visual Studio Community, MySQL Workbench, GitHub Desktop |
| Hardware previsto | ESP32 DevKit V1 e MFRC522 (RC522) |
| Firmware e simulação | C++, Arduino Framework e Wokwi |

A versão alvo do .NET será confirmada após configurar o Visual Studio.

## Fluxo previsto

1. O colaborador aproxima o cartão do leitor RC522.
2. O leitor comunica com o ESP32 através de SPI.
3. O ESP32 envia o UID por comunicação série USB para a aplicação.
4. A aplicação identifica um colaborador com cartão e conta ativos e abre a área de empréstimos.
5. O colaborador seleciona um equipamento disponível e confirma o empréstimo.
6. O administrador regista a devolução e verifica a condição do equipamento.

## Base de dados

O esquema consolidado mantém seis tabelas: Users, RFIDCards, Categories, Equipment, Loans e Returns. Utiliza restrições UNIQUE/CHECK, sete chaves estrangeiras, duas vistas (disponibilidade e histórico) e dois procedimentos transacionais (empréstimo e devolução).

**Instalação nova:** executar `TrackRFID.sql` numa instância sem o esquema TrackRFID. Não executar este script sobre uma base existente. Contém somente dados fictícios e não contém instruções DROP.

**Base existente:** preservar a base e o backup; consultar [database/MIGRACOES.md](database/MIGRACOES.md). As migrações 01 e 02 são para o esquema antigo e não devem ser executadas numa instalação nova ou numa base já migrada.

Em 27/12/2026, 73 verificações passaram em MySQL 8.4.7 isolado, incluindo a restauração do backup local de 17/12 e uma instalação nova independente, restrições, movimentos e concorrência de dois clientes. No mesmo dia, a base principal foi migrada após confirmação e backup atualizado. As verificações finais de leitura passaram sem anomalias e todos os registos existentes foram preservados. Os testes não equivalem a autenticação e aplicação C# implementadas.

## Estrutura

```text
TrackRFID/
├── .gitattributes
├── .gitignore
├── README.md
├── TrackRFID.sql                # instalação nova consolidada
├── Demonstracao.sql             # consultas de leitura
├── Modelo_ER.png                # modelo entidade-relação consolidado
├── TrackRFID.html               # protótipo HTML independente
├── database/
│   ├── MIGRACOES.md
│   ├── migrations/
│   │   ├── 00_verificacao.sql
│   │   ├── 01_integridade.sql
│   │   └── 02_operacoes.sql
│   └── tests/
│       ├── validacao_final.sql
│       └── resultados.md
└── TrackRFID/
    └── TrackRFID.slnx           # solução ainda sem projeto
```

## Estado do desenvolvimento

- [x] Conceito aprovado pelo orientador e primeira fase apresentada.
- [x] Repositório, solução e protótipo HTML independente.
- [x] Esquema consolidado e migrações testadas sobre backup e instalação nova isolada.
- [x] Verificar e migrar a base local principal (backup preservado; verificações finais sem anomalias).
- [ ] Projeto WPF e MVVM, primeira ligação MySQL.
- [ ] Gestão de equipamentos, colaboradores e cartões.
- [ ] Empréstimos, devoluções e autenticação integrados na aplicação.
- [ ] Integração RFID e testes com hardware.
- [ ] Testes finais.

## Segurança

Nunca versionar credenciais MySQL, palavras-passe reais, dados pessoais, ficheiros temporários ou backups. O UID é identificação básica, não autenticação forte. A aplicação futura deverá verificar a identidade e permissões, utilizar uma conta MySQL própria com privilégios mínimos, consultas parametrizadas e os procedimentos para escrever movimentos. Os utilizadores fictícios ainda não têm hash e não podem iniciar sessão administrativa real.
