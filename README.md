# ChompClock

Aplicação móvel desenvolvida no âmbito do PBL 07 da Licenciatura em Engenharia Informática (2026/2027), nas unidades curriculares de Programação de Dispositivos Móveis, Programação Orientada por Objetos e Bases de Dados.

## Objetivo

A ChompClock ajuda os agregados familiares a organizar os alimentos disponíveis em casa, acompanhar quantidades e prazos de validade, preparar listas de compras e registar consumos e desperdícios.

## Tecnologias

- Flutter e Dart para a aplicação móvel.
- Supabase Auth para autenticação.
- PostgreSQL no Supabase para persistência dos dados.
- MySQL Workbench para o DER da primeira entrega, posteriormente adaptado ao PostgreSQL.

## Funcionalidades previstas no MVP

- Registo e início de sessão.
- Criação e seleção de famílias, convites e permissões.
- Inventário alimentar por produto, lote, quantidade, local e prazo de validade.
- Consumos, desperdícios e histórico de movimentos.
- Listas de compras partilhadas e passagem de artigos comprados para o inventário.
- Alertas de validade dentro da aplicação.
- Painel e estatísticas familiares.

A implementação efetiva de cada módulo deve ser confirmada no código publicado neste repositório, que deve corresponder à versão demonstrada na apresentação do PBL.

## Requisitos para desenvolvimento

- Flutter SDK compatível com o `pubspec.yaml` do projeto.
- Android Studio e Android SDK, ou dispositivo Android configurado.
- VS Code com as extensões Dart e Flutter (opcional).
- Projeto Supabase com o esquema, as funções SQL e as políticas RLS necessárias.

O grupo confirmou em 31 de dezembro de 2026 a execução local com Flutter 3.47.7 e Dart 3.13.5. Estes valores documentam o ambiente utilizado, mas não substituem a verificação de compatibilidade no computador de cada utilizador.

## Execução local

Na pasta raiz do projeto:

```bash
flutter pub get
flutter devices
flutter run
```

As configurações de acesso ao Supabase devem corresponder ao projeto utilizado pelo grupo. Não publicar palavras-passe, chaves `service_role`, tokens privados nem credenciais em ficheiros enviados ao repositório. As chaves publicáveis do Supabase destinam-se à aplicação cliente, desde que as políticas RLS estejam corretamente definidas.

## Verificações técnicas

```bash
flutter analyze
flutter test
flutter build apk --release
```

Se a compilação tiver sucesso, o APK estará em:

```text
build/app/outputs/flutter-apk/app-release.apk
```

O grupo reportou, em 31 de dezembro de 2026, análise estática sem problemas, 17 testes automáticos aprovados e geração de um APK de 58,1 MB. Estes resultados referem-se à versão local testada nessa data. Confirmar que o repositório contém exatamente o código dessa versão antes de apresentar estas verificações como representativas da branch principal.

## Base de dados

Guardar na pasta `database` os scripts SQL de criação das tabelas, inserção dos dados fictícios e consultas exigidas pelo PBL. Incluir também as funções RPC e políticas de segurança utilizadas pela aplicação, com indicação da ordem de execução e das eventuais dependências.

O modelo inicial do DER tem 13 tabelas. A estrutura final do Supabase inclui evoluções posteriores, nomeadamente a associação entre uma compra e o respetivo lote do inventário. O DER final deve representar essas alterações.

## Protótipo

Figma: https://www.figma.com/design/0BtRoBrgcUqgBbW0bZvDL3?node-id=76-2

## Documentação e autoria

Grupo PBL 07. A documentação técnica, os diagramas UML e os resultados de testes devem refletir o código efetivamente entregue. As referências a ferramentas e bibliotecas devem respeitar as condições de utilização aplicáveis.
