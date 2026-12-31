#!/usr/bin/env bash
set -euo pipefail

# Executar na raiz do projeto Flutter com: bash scripts/verificar_entrega.sh
# Para também gerar o APK: BUILD_APK=1 bash scripts/verificar_entrega.sh

if [[ ! -f "pubspec.yaml" ]]; then
  echo "Erro: executa este script na pasta do projeto que contém pubspec.yaml." >&2
  exit 2
fi
if ! command -v flutter >/dev/null 2>&1; then
  echo "Erro: Flutter não encontrado. Verifica a instalação e PATH." >&2
  exit 2
fi

mkdir -p relatorios_execucao
printf '\n[1/4] Dependências\n'
flutter pub get
printf '\n[2/4] Análise estática\n'
flutter analyze 2>&1 | tee relatorios_execucao/flutter_analyze.txt
printf '\n[3/4] Testes automatizados\n'
flutter test --coverage 2>&1 | tee relatorios_execucao/flutter_test.txt
printf '\n[4/4] Documentação do código\n'
if ! command -v dart >/dev/null 2>&1; then
  echo "Dart não encontrado. A documentação não será criada." >&2
  exit 2
fi
dart doc . 2>&1 | tee relatorios_execucao/dart_doc.txt

if [[ "${BUILD_APK:-0}" == "1" ]]; then
  printf '\n[APK] A compilar versão de release...\n'
  flutter build apk --release 2>&1 | tee relatorios_execucao/flutter_build_apk.txt
  echo "Verifica: build/app/outputs/flutter-apk/app-release.apk"
else
  echo "Para gerar APK: BUILD_APK=1 bash scripts/verificar_entrega.sh"
fi

echo "Verificações locais concluídas. Guardar os logs como evidência após rever dados sensíveis."
