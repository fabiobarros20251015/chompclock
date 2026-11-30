# Correspondência com o DER

A implementação parte das entidades do script `ChompClock_Workbench.sql` fornecido. O original foi copiado sem alterações para `database/referencia/`. Não foi executado nesta entrega e a aplicação não se liga à base de dados.

| Tabela do DER | Classe / representação na demonstração |
|---|---|
| utilizadores | `Utilizador`. O cliente não guarda `password_hash`. Perfis de teste, não contas autenticadas. |
| familias | `Familia`. Um inventário por família. |
| membros_familia | `MembroFamilia`, papel, estado e permissão local de edição. |
| convites | `Convite`, código local, email fictício, validade e permissão. |
| categorias | `Categoria`, catálogo de demonstração. |
| locais_armazenamento | `LocalArmazenamento`, associado à família. |
| produtos | `Produto`, nome, categoria e unidade. |
| itens_inventario | `ItemInventario`, lote e quantidade disponível. |
| movimentos_inventario | `MovimentoInventario`, entrada, consumo e desperdício. O ajuste não foi implementado. |
| motivos_desperdicio | `MotivoDesperdicio`, seleção obrigatória no desperdício. |
| listas_compras | `ListaCompras`, várias listas por família. |
| itens_lista_compras | `ItemListaCompras`, produto, quantidade e estado de compra. |
| alertas_validade | `AlertaValidade`, derivado dos lotes. Apenas as chaves de leitura são persistidas localmente. |

## Alterações propostas, ainda por validar no DER/UML

1. Permissão de edição: o SQL de referência contém papel e estado, mas não contém a autorização individual de edição acordada para o MVP. O código local usa `pode_editar_inventario` em membros e convites. O script `database/propostas/001_permissoes.sql` propõe acrescentar esse campo. Não é aplicado automaticamente e tem de ser refletido no Workbench e no UML se o grupo o aprovar.

2. Quantidade inicial do lote: o estado local conserva `quantidade_inicial_milli` para estimar o custo de perdas sem utilizar o saldo restante como denominador. No modelo relacional atual pode ser obtida a partir do movimento de entrada, desde que se mantenha uma única entrada por lote. Uma alternativa futura é um campo explícito, a discutir no modelo. Nenhuma nova coluna foi acrescentada ao SQL de referência.

3. Custo estimado de um movimento: o estado local guarda cêntimos estimados. No MySQL atual esse valor pode ser calculado a partir do preço do lote e da quantidade inicial. Se precisarem de preservar um preço histórico que possa ser alterado, será necessário desenhar essa regra antes da API. Na demonstração, o preço do lote fica bloqueado após o primeiro movimento de saída.

4. Alertas: esta versão não escreve linhas em `alertas_validade` nem utiliza os estados `enviado`/`pendente` como uma fila real. Mostra alertas derivados e guarda a leitura por perfil, lote e data. A entrega final deverá decidir se as notificações serão agendadas localmente ou geridas por backend.

5. Preferência de antecedência: é local ao dispositivo, não uma tabela adicional. O modelo futuro deverá indicar se a preferência é individual, familiar ou local.

6. A demo permite uma família ativa por perfil. A tabela de membros continua a admitir relações entre vários utilizadores e famílias. A gestão de múltiplas famílias por conta fica para uma versão futura.

## Regras implementadas

- Um membro ativo só pode escrever se for administrador ou tiver autorização de edição.
- A mesma autorização controla inventário, movimentos, locais e compras.
- Só o administrador cria convites e altera permissões de membros.
- Cada lote pertence à família atual e a um local dessa família.
- Uma saída tem quantidade positiva e não pode exceder o saldo do lote.
- Desperdício exige motivo. Consumo não aceita motivo de desperdício.
- A data pode estar vazia. Não existe descarte automático por data.
- Lotes esgotados deixam de aparecer nos alertas, mas conservam histórico.
- Um lote só pode ser eliminado como registo errado antes de qualquer consumo ou desperdício. Nesse caso remove-se também a entrada inicial, após confirmação.
- Os preços desconhecidos permanecem desconhecidos. Não são tratados como zero.
- Quantidades de unidades diferentes não são somadas em estatísticas.
- A alteração de saldo e a criação do movimento são guardadas no mesmo estado local.

## Próxima etapa: API e MySQL

Antes de integrar, validar o script de referência e as alterações propostas no Workbench. A aplicação móvel não deverá receber credenciais MySQL.

O backend deverá implementar autenticação e autorização em todas as operações. Exemplos de operações futuras:

- Criar conta, iniciar sessão e terminar sessão.
- Consultar família, membros e convites.
- Consultar produtos, locais e lotes da família autorizada.
- Criar um lote e a sua entrada numa transação.
- Consumir/desperdiçar com bloqueio ou controlo de versão do lote e validação do saldo no servidor.
- Consultar o histórico, gerir listas e entregar alertas.

Não basta enviar o estado JSON completo desta demonstração para um endpoint genérico. O backend deve aceitar operações de negócio, validar o utilizador, ignorar permissões declaradas pelo cliente e impedir acessos entre famílias.

O padrão Repository fica demonstrado pela interface `AppRepository` e pelas implementações local e em memória. O controlador expõe casos de uso e notifica a interface com `ChangeNotifier`. A futura fronteira remota poderá ser dividida em repositórios de inventário, família e compras.
