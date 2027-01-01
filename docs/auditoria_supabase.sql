-- ChompClock | Grupo PBL 07
-- AUDITORIA DE LEITURA: NÃO CRIA, ALTERA NEM ELIMINA DADOS.
-- Executar no SQL Editor do projeto Supabase depois de validar a identidade do projeto.
-- Guardar as saídas relevantes e anexar ao relatório com dados pessoais ocultados.
-- Executar com a consciência de que o SQL Editor dispõe de privilégios superiores aos da app.
-- Os resultados não substituem testes de políticas RLS com sessões reais de duas contas.

-- A. Confirmar quais das 13 tabelas esperadas existem no esquema public.
WITH tabelas_esperadas(nome) AS (
  VALUES ('utilizadores'),('familias'),('membros_familia'),('convites'),
         ('categorias'),('produtos'),('locais_armazenamento'),
         ('itens_inventario'),('movimentos_inventario'),('motivos_desperdicio'),
         ('listas_compras'),('itens_lista_compras'),('alertas_validade')
)
SELECT nome AS tabela, to_regclass('public.' || nome) IS NOT NULL AS existe
FROM tabelas_esperadas ORDER BY nome;

-- B. Contar os registos existentes, sem devolver dados pessoais.
-- Estes totais demonstram apenas a quantidade atual de registos, não o cumprimento
-- automático da exigência de registos fictícios por tabela na Entrega 2.
SELECT 'utilizadores' AS tabela, count(*)::bigint AS registos FROM public.utilizadores
UNION ALL SELECT 'familias', count(*) FROM public.familias
UNION ALL SELECT 'membros_familia', count(*) FROM public.membros_familia
UNION ALL SELECT 'convites', count(*) FROM public.convites
UNION ALL SELECT 'categorias', count(*) FROM public.categorias
UNION ALL SELECT 'produtos', count(*) FROM public.produtos
UNION ALL SELECT 'locais_armazenamento', count(*) FROM public.locais_armazenamento
UNION ALL SELECT 'itens_inventario', count(*) FROM public.itens_inventario
UNION ALL SELECT 'movimentos_inventario', count(*) FROM public.movimentos_inventario
UNION ALL SELECT 'motivos_desperdicio', count(*) FROM public.motivos_desperdicio
UNION ALL SELECT 'listas_compras', count(*) FROM public.listas_compras
UNION ALL SELECT 'itens_lista_compras', count(*) FROM public.itens_lista_compras
UNION ALL SELECT 'alertas_validade', count(*) FROM public.alertas_validade
ORDER BY tabela;

-- C. Confirmar a proteção RLS nas tabelas do esquema public.
SELECT tablename AS tabela, rowsecurity AS rls_ativa
FROM pg_tables
WHERE schemaname = 'public'
  AND tablename IN (
    'utilizadores','familias','membros_familia','convites','categorias',
    'produtos','locais_armazenamento','itens_inventario',
    'movimentos_inventario','motivos_desperdicio',
    'listas_compras','itens_lista_compras','alertas_validade'
  )
ORDER BY tablename;

-- D. Listar as políticas RLS sem devolver informação dos utilizadores.
SELECT tablename AS tabela, policyname AS politica, cmd AS operacao, roles AS papeis
FROM pg_policies
WHERE schemaname = 'public'
ORDER BY tablename, policyname;

-- E. Confirmar a coluna que liga uma compra ao lote do inventário.
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'itens_lista_compras'
  AND column_name = 'id_item_inventario';

-- F. Confirmar as restrições de integridade introduzidas na versão 0.9.
SELECT conname AS restricao, contype AS tipo,
       pg_get_constraintdef(oid) AS definicao
FROM pg_constraint
WHERE conrelid = 'public.itens_lista_compras'::regclass
  AND conname LIKE 'cc09_%'
ORDER BY conname;

-- G. Confirmar que as funções de compras, convites e estatísticas existem.
SELECT p.proname AS funcao, n.nspname AS esquema,
       pg_get_function_identity_arguments(p.oid) AS argumentos
FROM pg_proc AS p
JOIN pg_namespace AS n ON n.oid = p.pronamespace
WHERE p.proname LIKE 'cc09_%'
   OR p.proname LIKE 'cc10_%'
   OR p.proname LIKE 'cc11_%'
ORDER BY p.proname, n.nspname;

-- H. Resumo da integridade dos principais relacionamentos (sem dados pessoais).
-- Cada SELECT devolve zero quando não há órfãos desse tipo.
SELECT 'lotes_sem_familia' AS indicador, count(*)::bigint AS total
FROM public.itens_inventario i LEFT JOIN public.familias f ON f.id_familia=i.id_familia
WHERE f.id_familia IS NULL
UNION ALL
SELECT 'movimentos_sem_lote',count(*)
FROM public.movimentos_inventario m LEFT JOIN public.itens_inventario i ON i.id_item=m.id_item
WHERE i.id_item IS NULL
UNION ALL
SELECT 'artigos_sem_lista',count(*)
FROM public.itens_lista_compras a LEFT JOIN public.listas_compras l ON l.id_lista=a.id_lista
WHERE l.id_lista IS NULL;

-- Nota: testar com duas contas e famílias diferentes a partir da app Flutter.
-- O SQL Editor não representa as permissões efetivas do papel authenticated.
