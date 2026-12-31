# ChompClock | G07 | Plano de testes da versão final

Este plano documenta o que tem de ser executado no emulador Android e com duas contas reais no Supabase. Não substitui os resultados da execução.

Preencher em cada teste: data, dispositivo, conta utilizada, resultado (Passou/Falhou), evidência e erro (se existir). Usar emails de teste, nunca credenciais reais.

| ID | Área | Procedimento | Resultado esperado | Estado |
| --- | --- | --- | --- | --- |
| T01 | Autenticação | Criar conta A, confirmar email se ativo, entrar e sair. | Sessão criada e terminada; ecrãs protegidos bloqueados após logout. | Por executar |
| T02 | Sessão | Fechar e reabrir a aplicação após login. | Sessão recuperada ou login solicitado segundo a configuração. | Por executar |
| T03 | Famílias | Criar família A a partir da conta A. | Uma única família e adesão de administrador. | Por executar |
| T04 | Convites | A convidar B, B aderir com código correto. | B entra na família A; convite fica aceite. | Por executar |
| T05 | Convites | Tentar reutilizar o código ou usar outro email. | O servidor rejeita a operação. | Por executar |
| T06 | Permissões | Conta B sem edição tenta adicionar ou retirar stock. | Operação rejeitada pela base de dados. | Por executar |
| T07 | Isolamento | Criar família B com outra conta; procurar dados da A. | Dados da A indisponíveis para membros fora dessa família. | Por executar |
| T08 | Inventário | Adicionar 3 embalagens de leite com validade e preço. | Lote persistido, movimento de entrada registado. | Por executar |
| T09 | Lotes | Adicionar novo lote do mesmo produto, com validade diferente. | Dois registos distintos; não se sobrepõem. | Por executar |
| T10 | Consumo | Consumir 1 embalagem do lote de 3. | Quantidade passa a 2; movimento associado ao utilizador. | Por executar |
| T11 | Stock | Consumir 4 embalagens quando há 2. | Erro tratado; stock e histórico não mudam. | Por executar |
| T12 | Desperdício | Desperdiçar 0,5 e escolher motivo. | Quantidade passa a 1,5; movimento e motivo guardados. | Por executar |
| T13 | Desperdício | Submeter desperdício sem motivo. | Pedido rejeitado sem alterar stock. | Por executar |
| T14 | Compras | Criar lista, adicionar dois produtos e marcar um comprado. | Lista persiste no Supabase e mostra estados corretos. | Por executar |
| T15 | Compra -> stock | Registar um artigo comprado no inventário. | Lote criado, artigo associado ao lote. | Por executar |
| T16 | Duplicação | Repetir a ação do teste T15, incluindo dois toques rápidos. | Não cria segundo lote; operação idempotente. | Por executar |
| T17 | Validade | Criar lote com validade para amanhã. | Aparece nos alertas; pode ser marcado como lido. | Por executar |
| T18 | Expirado | Criar lote com validade de ontem e stock positivo. | Indicador de expirados aumenta; o lote não é eliminado. | Por executar |
| T19 | Painel | Comparar indicadores com entradas reais. | Contagens correspondem à família selecionada. | Por executar |
| T20 | Custos | Registar 3 unidades por 3,60 €, desperdiçar 1. | Estimativa de perda: 1,20 €; preços opcionais não geram custos fictícios. | Por executar |
| T21 | Estatísticas | Registar consumo e desperdício e mudar período. | Indicadores e período coerentes com os movimentos. | Por executar |
| T22 | Offline/erro | Desativar ligação e tentar atualizar painel. | Mensagem de erro clara, opção de repetir sem crash. | Por executar |
| T23 | Interface | Abrir ecrãs no emulador, testar teclado e scroll. | Sem campos cortados, overflow ou navegação bloqueada. | Por executar |
| T24 | Segurança | Fazer logout e repetir chamadas previamente abertas. | Não é possível consultar dados protegidos sem sessão. | Por executar |

## Evidências a guardar

- Capturas do ecrã para T03, T08, T10, T12, T14, T15, T17 e T19.
- Captura do `flutter analyze` com zero erros.
- Resultado completo de `flutter test` e, quando possível, cobertura dos testes.
- Captura das tabelas e RLS no Supabase sem dados pessoais.
- Nome, arquitetura e tamanho do APK gerado no Mac.

## Observação de segurança

O SQL Editor do Supabase é executado com permissões elevadas e não comprova o isolamento RLS. Os testes T05-T07 e T24 devem ser feitos com sessões normais de duas contas independentes no telemóvel ou em clientes autenticados.
