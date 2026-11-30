# Estado de validação

Pacote: ChompClock 0.1.0, preparado em 10 de novembro de 2026.

## Efetuado no ambiente de preparação

- Confirmação do conteúdo do SQL de referência e do UML disponível.
- Consulta live dos ecrãs Início e Adicionar alimento no Figma.
- Inspeção dos imports relativos e existência dos ficheiros referidos.
- Verificação lexical de ficheiros Dart e equilíbrio de delimitadores fora de strings/comentários.
- Leitura das configurações YAML/JSON.
- Verificação da sintaxe shell dos scripts com `bash -n`.
- Verificação do conteúdo e integridade do ZIP final.

Estas verificações não compilam nem executam Dart.

## Por executar no Mac

- `flutter pub get` e resolução/lockfile das dependências.
- `flutter analyze`.
- `flutter test`: 28 testes unitários e 4 testes de widgets escritos.
- Execução no simulador iOS e no emulador Android.
- Execução web e confirmação visual do layout.
- Geração de APK e compilação iOS, quando forem necessárias.

O ambiente de preparação não dispõe do Flutter/Dart e não conseguiu obter o SDK pela rede. Não foi atribuído um resultado fictício aos testes e não se declara compatibilidade de compilação já verificada.

Os passos de teste manual estão em ROTEIRO_DE_TESTE.md. Registar os resultados reais da equipa após a execução.
