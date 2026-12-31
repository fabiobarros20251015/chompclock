-- Consulta de auditoria. Não modifica dados nem permissões.
-- Executar no Supabase SQL Editor e comparar com testes T06/T07/T24.
-- Uma política existente não prova por si só que o acesso está seguro.
SELECT
  c.relname AS tabela,
  c.relrowsecurity AS rls_ativa,
  has_table_privilege('authenticated', c.oid, 'SELECT') AS role_pode_select,
  COUNT(p.policyname) AS numero_politicas
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
LEFT JOIN pg_policies p ON p.schemaname = n.nspname AND p.tablename = c.relname
WHERE n.nspname = 'public'
  AND c.relkind IN ('r', 'p')
  AND c.relname IN (
    'utilizadores', 'familias', 'membros_familia', 'convites',
    'categorias', 'locais_armazenamento', 'produtos',
    'itens_inventario', 'motivos_desperdicio', 'movimentos_inventario',
    'listas_compras', 'itens_lista_compras', 'alertas_validade'
  )
GROUP BY c.relname, c.relrowsecurity, c.oid
ORDER BY c.relname;
