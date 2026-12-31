# ChompClock | Grupo PBL 07

Aplicação Flutter/Dart para gestão doméstica e partilhada de alimentos, com autenticação Supabase e base de dados PostgreSQL. O objetivo é acompanhar existências, prazos de validade, consumo, desperdício e listas de compras.

Este texto é uma base para o README do repositório. Atualizar os pontos indicados antes da entrega final. Não publicar o repositório sem confirmar as permissões e retirar credenciais privadas.

## Equipa

- Diana Cristina Silva Morais (20251270)
- Fábio Duarte Fernandes de Barros (20251015)
- Rui Pedro Almeida de Jesus (20251590)
- Pedro Miguel Andrade Martins Marques (20250882)

## Tecnologias

- Flutter / Dart, aplicação Android.
- Supabase Auth para autenticação.
- PostgreSQL no Supabase e regras de acesso RLS.
- SQL (tabelas, funções e políticas).
- PlantUML, MySQL Workbench e Figma para a modelação.

## Instalação

1. Instalar Flutter, Android Studio e respetivos SDKs.
2. Clonar este repositório e abrir a pasta que contém `pubspec.yaml`.
3. Configurar a URL e a chave **pública** do Supabase nos locais previstos no projeto. Nunca utilizar chaves `service_role` no Flutter.
4. Executar:

```bash
flutter pub get
flutter doctor
flutter analyze
flutter test
flutter run
```

## Validações finais

```bash
flutter test --coverage
dart doc .
flutter build apk --release
```

O APK de uma compilação universal fica normalmente em `build/app/outputs/flutter-apk/app-release.apk`.

## Modelo de dados

Baseado nas 13 tabelas do DER de novembro de 2026. A implementação posterior incluiu adaptações (por exemplo, ligação entre compras e lotes). Atualizar o modelo relacional final e os scripts para coincidir com a base de dados em execução.

## Estado e limitações

[Preencher depois de verificar no dispositivo Android real: funcionalidades concluídas, limitações, testes realizados, versão do Flutter e URL do protótipo Figma.]

## Autores e unidade curricular

Grupo PBL 07, Licenciatura em Engenharia Informática, 2026/2027.
