-- PROPOSTA A VALIDAR COM O GRUPO. Não é executada pela aplicação.
-- Complementa o script de referência, sem alterar o ficheiro original.
-- Executar uma única vez, após criar a base chompclock e confirmar o modelo.
USE chompclock;

ALTER TABLE membros_familia
  ADD COLUMN pode_editar_inventario BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE convites
  ADD COLUMN pode_editar_inventario BOOLEAN NOT NULL DEFAULT FALSE;

-- Um administrador tem sempre edição pelas regras de negócio.
-- A API terá de verificar a autorização em cada pedido de escrita.
-- Ao aceitar um convite, a API copia a permissão para membros_familia.
