# Roteiro de demonstração no Mac

Este roteiro descreve resultados esperados. Não é um registo de testes já executados.

## 1. Preparação

Executar o script de preparação, `flutter analyze` e `flutter test`. Abrir a aplicação num simulador/emulador ou no Chrome. Entrar como Fábio.

## 2. Consumo e desperdício

1. Abrir Inventário e escolher o lote inicial de 6 iogurtes, com preço total de 3,60 €.
2. Registar consumo de 4 unidades. O stock esperado é 2.
3. Tentar consumir 3 unidades. A aplicação deve recusar, sem criar movimento.
4. Registar desperdício de 2 unidades e escolher um motivo.
5. O stock esperado é 0, o lote deixa de gerar alertas e o custo estimado da perda é 1,20 €.
6. Consultar Histórico. Devem existir a entrada e as duas saídas, com autor e data.

Repor os dados de demonstração no perfil para repetir o cenário.

## 3. Permissões

1. Trocar para Rui. Consultar inventário e compras.
2. Confirmar que não é possível adicionar, consumir, desperdiçar ou alterar compras.
3. Trocar para Fábio, abrir a família e autorizar edição ao Rui.
4. Voltar ao Rui e confirmar que pode registar uma operação.

## 4. Lotes diferentes

Adicionar o mesmo produto e unidade, mas com outra validade. Confirmar que aparecem dois lotes separados. Filtrar por local e pesquisar pelo nome.

## 5. Lista de compras

Adicionar um produto, marcá-lo como comprado e desmarcá-lo. Confirmar que o inventário não aumenta automaticamente. Criar uma segunda lista e verificar que os itens não mudam de lista.

## 6. Família e convite local

Criar um convite com um email fictício novo e sem permissão de edição. Copiar o código, trocar de perfil e criar uma pessoa com esse email e código. Deve aderir à família e poder apenas consultar. Um email diferente ou código inexistente deve ser recusado.

## 7. Dados guardados

Adicionar um alimento e fechar a aplicação. Abrir a mesma instalação e verificar se está presente. No Chrome, utilizar o mesmo perfil e origem. Dados de uma instalação não aparecem automaticamente noutro dispositivo.

## 8. Alertas

Experimentar as antecedências de 1, 3, 5 e 7 dias nas preferências. Marcar um alerta como lido. Ao trocar de utilizador, a leitura não deve ser partilhada. Confirmar que um lote esgotado não aparece e um lote sem validade não gera alerta.

## 9. Adaptabilidade

Verificar o layout num iPhone virtual e num emulador Android. Aumentar o tamanho do texto nas definições do sistema. Abrir os formulários com o teclado visível e confirmar que se consegue chegar ao botão de guardar.
