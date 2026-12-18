# TrackRFID

Aplicação desktop para gestão de empréstimos e devoluções de equipamentos audiovisuais numa empresa fictícia. Projeto individual desenvolvido no âmbito da Prova de Aptidão Profissional (PAP).

## Objetivos

- Organizar equipamentos por categoria e consultar a sua disponibilidade.
- Gerir colaboradores e cartões RFID.
- Registar empréstimos e devoluções, incluindo o estado do equipamento.
- Consultar o histórico de movimentações e identificar empréstimos atrasados.
- Identificar colaboradores através de um leitor RFID ligado a um ESP32.

## Perfis previstos

| Perfil | Responsabilidades |
|---|---|
| Administrador | Gestão de colaboradores, cartões, categorias e equipamentos; registo e confirmação de movimentações; consulta do histórico. |
| Colaborador | Identificação através do cartão RFID, consulta de disponibilidade e registo dos seus próprios empréstimos. |

O prazo predefinido de empréstimo será de 48 horas, ajustável no formulário. A devolução é confirmada pelo administrador.

## Tecnologias

| Componente | Tecnologia |
|---|---|
| Aplicação desktop | C#, WPF, XAML e MVVM |
| Base de dados | MySQL 8.4.7, MySqlConnector |
| Desenvolvimento | Visual Studio Community, MySQL Workbench, GitHub Desktop |
| Hardware previsto | ESP32 DevKit V1 e MFRC522 (RC522) |
| Firmware e simulação | C++, Arduino Framework e Wokwi |

A versão alvo do .NET será confirmada após a configuração do Visual Studio.

## Funcionamento previsto

1. O colaborador aproxima o cartão do leitor RC522.
2. O leitor comunica com o ESP32 através de SPI.
3. O ESP32 envia o UID por comunicação série USB para a aplicação.
4. A aplicação identifica um colaborador ativo e apresenta a área de empréstimos.
5. O colaborador seleciona um equipamento disponível e confirma o empréstimo.
6. O administrador regista a devolução e verifica o estado do equipamento.

## Estrutura atual

## Estrutura atual

```text
TrackRFID/
├── database/
│   ├── migrations/
│   │   ├── 00_verificacao.sql    # Diagnóstico da base de dados
│   │   ├── 01_integridade.sql   # Migração de integridade
│   │   └── 02_operacoes.sql     # Vistas e procedimentos armazenados
│   └── MIGRACOES.md             # Documentação das migrações
├── TrackRFID/
│   └── TrackRFID.slnx           # Solução Visual Studio
├── .gitattributes               # Configuração de atributos Git
├── Demonstracao.sql             # Consultas de demonstração
├── Modelo_ER.png                # Diagrama entidade-relação
├── README.md                    # Documentação do projeto
├── TrackRFID.html               # Protótipo de Interface
└── TrackRFID.sql                # Esquema inicial e dados fictícios
```

O esquema inicial contém seis tabelas: Users, RFIDCards, Categories, Equipment, Loans e Returns. Os scripts 01_integridade.sql e 02_operacoes.sql foram preparados e testados isoladamente. A validação numa cópia da base local continua pendente. Não voltar a executar o esquema inicial sobre tabelas existentes.

## Estado do desenvolvimento

- [x] Conceito aprovado pelo professor orientador
- [x] Repositório e solução criados
- [x] Esquema inicial MySQL com dados fictícios
- [ ] Migrações e testes de integridade da base existente
- [ ] Projeto WPF e organização segundo MVVM
- [ ] Gestão de equipamentos, colaboradores e cartões
- [ ] Empréstimos, devoluções e autenticação
- [ ] Integração RFID e testes com hardware
- [ ] Testes finais e documentação

O projeto encontra-se em desenvolvimento. A aplicação WPF e a integração física ainda não estão implementadas. A demonstração da 1.ª fase é um protótipo HTML independente com dados fictícios em memória.

## Segurança e instalação

O repositório não deve conter credenciais MySQL, palavras-passe reais, dados pessoais reais ou ficheiros temporários do Visual Studio. Utilizar dados fictícios para testes. As instruções de instalação da aplicação serão acrescentadas quando existir um projeto WPF funcional.


