-- ChompClock | Modelo inicial para MySQL Workbench | MySQL 8.0+
-- Importar via File > Open SQL Script e executar.
-- Para criar o modelo EER: Database > Reverse Engineer.
CREATE DATABASE IF NOT EXISTS chompclock CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE chompclock;

CREATE TABLE utilizadores (
 id_utilizador INT AUTO_INCREMENT PRIMARY KEY,
 nome VARCHAR(120) NOT NULL,
 email VARCHAR(190) NOT NULL UNIQUE,
 password_hash VARCHAR(255) NOT NULL,
 criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE familias (
 id_familia INT AUTO_INCREMENT PRIMARY KEY,
 nome VARCHAR(120) NOT NULL,
 criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 criado_por INT NOT NULL,
 CONSTRAINT fk_familias_criador FOREIGN KEY (criado_por) REFERENCES utilizadores(id_utilizador)
) ENGINE=InnoDB;

CREATE TABLE membros_familia (
 id_membro INT AUTO_INCREMENT PRIMARY KEY,
 id_familia INT NOT NULL,
 id_utilizador INT NOT NULL,
 papel ENUM('administrador','membro') NOT NULL DEFAULT 'membro',
 estado ENUM('ativo','inativo') NOT NULL DEFAULT 'ativo',
 aderiu_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY uq_membro_familia (id_familia,id_utilizador),
 CONSTRAINT fk_membros_familia FOREIGN KEY (id_familia) REFERENCES familias(id_familia),
 CONSTRAINT fk_membros_utilizador FOREIGN KEY (id_utilizador) REFERENCES utilizadores(id_utilizador)
) ENGINE=InnoDB;

CREATE TABLE convites (
 id_convite INT AUTO_INCREMENT PRIMARY KEY,
 id_familia INT NOT NULL,
 convidado_por INT NOT NULL,
 email_destino VARCHAR(190) NOT NULL,
 codigo VARCHAR(80) NOT NULL UNIQUE,
 estado ENUM('pendente','aceite','recusado','expirado') NOT NULL DEFAULT 'pendente',
 expira_em DATETIME NOT NULL,
 CONSTRAINT fk_convites_familia FOREIGN KEY (id_familia) REFERENCES familias(id_familia),
 CONSTRAINT fk_convites_remetente FOREIGN KEY (convidado_por) REFERENCES utilizadores(id_utilizador)
) ENGINE=InnoDB;

CREATE TABLE categorias (
 id_categoria INT AUTO_INCREMENT PRIMARY KEY,
 nome VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE locais_armazenamento (
 id_local INT AUTO_INCREMENT PRIMARY KEY,
 id_familia INT NOT NULL,
 nome VARCHAR(100) NOT NULL,
 UNIQUE KEY uq_local_familia (id_familia,nome),
 UNIQUE KEY uq_local_id_familia (id_local,id_familia),
 CONSTRAINT fk_locais_familia FOREIGN KEY (id_familia) REFERENCES familias(id_familia)
) ENGINE=InnoDB;

CREATE TABLE produtos (
 id_produto INT AUTO_INCREMENT PRIMARY KEY,
 id_categoria INT NOT NULL,
 nome VARCHAR(150) NOT NULL,
 unidade_medida ENUM('unidade','g','kg','ml','l') NOT NULL,
 CONSTRAINT fk_produtos_categoria FOREIGN KEY (id_categoria) REFERENCES categorias(id_categoria)
) ENGINE=InnoDB;

CREATE TABLE itens_inventario (
 id_item INT AUTO_INCREMENT PRIMARY KEY,
 id_familia INT NOT NULL,
 id_produto INT NOT NULL,
 id_local INT NOT NULL,
 registado_por INT NOT NULL,
 quantidade_atual DECIMAL(10,3) NOT NULL,
 validade DATE NULL,
 preco_total DECIMAL(10,2) NULL,
 criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CHECK (quantidade_atual >= 0),
 CHECK (preco_total IS NULL OR preco_total >= 0),
 CONSTRAINT fk_itens_familia FOREIGN KEY (id_familia) REFERENCES familias(id_familia),
 CONSTRAINT fk_itens_produto FOREIGN KEY (id_produto) REFERENCES produtos(id_produto),
 CONSTRAINT fk_itens_local_familia FOREIGN KEY (id_local,id_familia) REFERENCES locais_armazenamento(id_local,id_familia),
 CONSTRAINT fk_itens_registado_por FOREIGN KEY (registado_por) REFERENCES utilizadores(id_utilizador)
) ENGINE=InnoDB;

CREATE TABLE motivos_desperdicio (
 id_motivo INT AUTO_INCREMENT PRIMARY KEY,
 descricao VARCHAR(180) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE movimentos_inventario (
 id_movimento INT AUTO_INCREMENT PRIMARY KEY,
 id_item INT NOT NULL,
 id_utilizador INT NOT NULL,
 id_motivo INT NULL,
 tipo ENUM('entrada','consumo','desperdicio','ajuste') NOT NULL,
 quantidade DECIMAL(10,3) NOT NULL,
 registado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CHECK (quantidade > 0),
 CONSTRAINT fk_movimentos_item FOREIGN KEY (id_item) REFERENCES itens_inventario(id_item),
 CONSTRAINT fk_movimentos_utilizador FOREIGN KEY (id_utilizador) REFERENCES utilizadores(id_utilizador),
 CONSTRAINT fk_movimentos_motivo FOREIGN KEY (id_motivo) REFERENCES motivos_desperdicio(id_motivo),
 CHECK ((tipo = 'desperdicio' AND id_motivo IS NOT NULL) OR (tipo <> 'desperdicio' AND id_motivo IS NULL))
) ENGINE=InnoDB;

CREATE TABLE listas_compras (
 id_lista INT AUTO_INCREMENT PRIMARY KEY,
 id_familia INT NOT NULL,
 criado_por INT NOT NULL,
 titulo VARCHAR(120) NOT NULL,
 criada_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CONSTRAINT fk_listas_familia FOREIGN KEY (id_familia) REFERENCES familias(id_familia),
 CONSTRAINT fk_listas_criador FOREIGN KEY (criado_por) REFERENCES utilizadores(id_utilizador)
) ENGINE=InnoDB;

CREATE TABLE itens_lista_compras (
 id_item_lista INT AUTO_INCREMENT PRIMARY KEY,
 id_lista INT NOT NULL,
 id_produto INT NOT NULL,
 quantidade DECIMAL(10,3) NOT NULL,
 comprado BOOLEAN NOT NULL DEFAULT FALSE,
 CHECK (quantidade > 0),
 CONSTRAINT fk_itens_lista_lista FOREIGN KEY (id_lista) REFERENCES listas_compras(id_lista),
 CONSTRAINT fk_itens_lista_produto FOREIGN KEY (id_produto) REFERENCES produtos(id_produto)
) ENGINE=InnoDB;

CREATE TABLE alertas_validade (
 id_alerta INT AUTO_INCREMENT PRIMARY KEY,
 id_item INT NOT NULL,
 id_utilizador INT NOT NULL,
 data_alerta DATETIME NOT NULL,
 estado ENUM('pendente','enviado','lido') NOT NULL DEFAULT 'pendente',
 CONSTRAINT fk_alertas_item FOREIGN KEY (id_item) REFERENCES itens_inventario(id_item),
 CONSTRAINT fk_alertas_utilizador FOREIGN KEY (id_utilizador) REFERENCES utilizadores(id_utilizador)
) ENGINE=InnoDB;
