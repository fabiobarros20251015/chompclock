# ChompClock | G07 | Checklist de preparação para fevereiro de 2027

O briefing final estabelece: entrega de documentação e vídeos em 01/02/2027 e apresentação em 02/02/2027. Confirmar no Canvas se houve alterações posteriores.

## PDM: aplicação Android

- [ ] MVP definido e correspondência entre ecrãs e funcionalidades reais.
- [ ] Registo/login, família, inventário, movimentos, compras e alertas demonstrados.
- [ ] Ecrãs sem dados fictícios ou opções antigas de demonstração.
- [ ] `flutter analyze` sem erros.
- [ ] `flutter test` a passar; falhas e correções registadas.
- [ ] Testes manuais em Android, sobretudo sem internet e com dois utilizadores.
- [ ] APK Android criado em release, instalado e aberto num dispositivo.
- [ ] Descrição das limitações face ao MVP aprovado.

## BD: base de dados

- [ ] Modelo relacional final revisto no Workbench, incluindo colunas posteriores à Entrega 1.
- [ ] Script único DDL + DML comentado que recria dados de teste (sem apagar dados de produção).
- [ ] Verificar contagens mínimas indicadas no briefing: pelo menos 20 registos nas tabelas aplicáveis, respeitando a exceção para tabelas de tipo e domínio.
- [ ] Script DQL comentado com todas as categorias de consultas solicitadas.
- [ ] Chaves, índices, normalização e regras de integridade explicadas.
- [ ] Políticas RLS e funções SQL revistas e testadas com contas de utilizador, não apenas com o SQL Editor.

## POO: modelação e arquitetura

- [ ] Diagramas de casos de uso, classes, atividades, sequência e componentes.
- [ ] Correspondência entre classes, código e serviços existentes.
- [ ] Identificar padrões de desenho efetivamente utilizados (não inventar padrões).
- [ ] Documentação Dart gerada com `dart doc .`.

## Entregáveis comuns

- [ ] Repositório GitHub e histórico de colaboração dos quatro elementos.
- [ ] `README.md`: requisitos, configuração, execução, testes e serviços.
- [ ] Código Flutter/Dart, SQL e diagramas entregues no repositório.
- [ ] APK ou WebAPK Android.
- [ ] Relatório técnico com pelo menos 5 páginas no modelo académico fornecido.
- [ ] Vídeo promocional até 2 minutos.
- [ ] Vídeo técnico até 6 minutos.
- [ ] URLs e artefactos submetidos no Canvas.
- [ ] Rever dados, screenshots, nomes e referências antes de publicar.

## Entrega segura

Nunca colocar no GitHub: chaves `service_role`, secrets, palavras-passe, ficheiros `.env` com credenciais, dados reais de terceiros ou backups privados da base de dados.
