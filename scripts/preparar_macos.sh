#!/usr/bin/env bash
# Gera apenas os projetos de plataforma, sem substituir lib/, test/ ou pubspec.yaml.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
if ! command -v flutter >/dev/null 2>&1; then
  printf '\nO comando flutter não foi encontrado. Abre um Terminal onde flutter --version funcione.\n' >&2
  exit 1
fi
printf '\nChompClock: preparar Android, iOS e web.\n'
flutter --version
if [[ ! -d android || ! -d ios || ! -d web ]]; then
  TEMP="$(mktemp -d "${TMPDIR:-/tmp}/chompclock-setup.XXXXXX")"
  trap 'rm -rf "$TEMP"' EXIT
  flutter create --project-name chompclock --org pt.pbl \
    --platforms=android,ios,web --no-pub "$TEMP/scaffold"
  for PLATFORM in android ios web; do
    if [[ ! -d "$PLATFORM" ]]; then
      cp -R "$TEMP/scaffold/$PLATFORM" "$ROOT/$PLATFORM"
      printf 'Criada pasta %s\n' "$PLATFORM"
    else
      printf 'Mantida pasta existente: %s\n' "$PLATFORM"
    fi
  done
  if [[ ! -f .metadata && -f "$TEMP/scaffold/.metadata" ]]; then
    cp "$TEMP/scaffold/.metadata" "$ROOT/.metadata"
  fi
fi
# Nome de apresentação iOS, sem mudar o identificador do projeto.
if [[ -x /usr/libexec/PlistBuddy && -f ios/Runner/Info.plist ]]; then
  /usr/libexec/PlistBuddy -c 'Set :CFBundleDisplayName ChompClock' ios/Runner/Info.plist || true
fi
flutter pub get
printf '\nPreparação concluída.\nPróximos comandos:\n  flutter analyze\n  flutter test\n  flutter devices\n  flutter run\n'
