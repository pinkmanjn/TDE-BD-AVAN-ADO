-- Biblioteca Digital | MySQL 8.0.18+ | instalação em banco novo
CREATE DATABASE IF NOT EXISTS biblioteca_digital CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE biblioteca_digital;

CREATE TABLE categoria (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(80) NOT NULL UNIQUE,
    CONSTRAINT ck_categoria_nome CHECK (CHAR_LENGTH(TRIM(nome)) > 0)
) ENGINE=InnoDB;
CREATE TABLE autor (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(150) NOT NULL,
    pais VARCHAR(80) NOT NULL DEFAULT 'Brasil',
    CONSTRAINT ck_autor_nome CHECK (CHAR_LENGTH(TRIM(nome)) > 0)
) ENGINE=InnoDB;
CREATE TABLE editora (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(120) NOT NULL UNIQUE
) ENGINE=InnoDB;
CREATE TABLE livro (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    categoria_id INT UNSIGNED NOT NULL,
    editora_id INT UNSIGNED NOT NULL,
    isbn CHAR(13) NOT NULL UNIQUE,
    titulo VARCHAR(200) NOT NULL,
    ano_publicacao SMALLINT UNSIGNED NOT NULL,
    CONSTRAINT ck_livro_ano CHECK (ano_publicacao BETWEEN 1450 AND 2100),
    CONSTRAINT fk_livro_categoria FOREIGN KEY (categoria_id) REFERENCES categoria(id) ON DELETE RESTRICT,
    CONSTRAINT fk_livro_editora FOREIGN KEY (editora_id) REFERENCES editora(id) ON DELETE RESTRICT
) ENGINE=InnoDB;
CREATE TABLE livro_autor (
    livro_id INT UNSIGNED NOT NULL,
    autor_id INT UNSIGNED NOT NULL,
    ordem SMALLINT UNSIGNED NOT NULL DEFAULT 1,
    papel ENUM('AUTOR','COAUTOR','ORGANIZADOR') NOT NULL DEFAULT 'AUTOR',
    PRIMARY KEY (livro_id, autor_id),
    UNIQUE (livro_id, ordem),
    CONSTRAINT ck_livro_autor_ordem CHECK (ordem > 0),
    CONSTRAINT fk_la_livro FOREIGN KEY (livro_id) REFERENCES livro(id) ON DELETE CASCADE,
    CONSTRAINT fk_la_autor FOREIGN KEY (autor_id) REFERENCES autor(id) ON DELETE RESTRICT
) ENGINE=InnoDB;
CREATE TABLE exemplar (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    livro_id INT UNSIGNED NOT NULL,
    tombo VARCHAR(30) NOT NULL UNIQUE,
    estado ENUM('DISPONIVEL','EMPRESTADO','MANUTENCAO') NOT NULL DEFAULT 'DISPONIVEL',
    CONSTRAINT fk_exemplar_livro FOREIGN KEY (livro_id) REFERENCES livro(id) ON DELETE RESTRICT
) ENGINE=InnoDB;
CREATE TABLE leitor (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(150) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    cidade VARCHAR(100) NOT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_leitor_ativo CHECK (ativo IN (0,1)),
    CONSTRAINT ck_leitor_nome CHECK (CHAR_LENGTH(TRIM(nome)) > 0),
    CONSTRAINT ck_leitor_email CHECK (email LIKE '%_@_%._%')
) ENGINE=InnoDB;
CREATE TABLE emprestimo (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    exemplar_id INT UNSIGNED NOT NULL,
    leitor_id INT UNSIGNED NOT NULL,
    data_emprestimo DATE NOT NULL,
    data_prevista DATE NOT NULL,
    data_devolucao DATE NULL,
    valor_multa DECIMAL(10,2) NOT NULL DEFAULT 0,
    -- Chave calculada: NULL é permitido várias vezes em UNIQUE; só um aberto por exemplar.
    exemplar_aberto INT UNSIGNED GENERATED ALWAYS AS (IF(data_devolucao IS NULL, exemplar_id, NULL)) STORED,
    UNIQUE KEY uq_exemplar_aberto (exemplar_aberto),
    CONSTRAINT ck_emprestimo_prazo CHECK (data_prevista >= data_emprestimo),
    CONSTRAINT ck_emprestimo_devolucao CHECK (data_devolucao IS NULL OR data_devolucao >= data_emprestimo),
    CONSTRAINT ck_emprestimo_multa CHECK (valor_multa >= 0 AND (data_devolucao IS NOT NULL OR valor_multa = 0)),
    CONSTRAINT fk_emprestimo_exemplar FOREIGN KEY (exemplar_id) REFERENCES exemplar(id) ON DELETE RESTRICT,
    CONSTRAINT fk_emprestimo_leitor FOREIGN KEY (leitor_id) REFERENCES leitor(id) ON DELETE RESTRICT
) ENGINE=InnoDB;
CREATE TABLE auditoria_emprestimo (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    emprestimo_id BIGINT UNSIGNED NOT NULL,
    evento ENUM('EMPRESTIMO','DEVOLUCAO') NOT NULL,
    ocorrido_em DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    usuario_sql VARCHAR(288) NOT NULL,
    CONSTRAINT fk_auditoria_emprestimo FOREIGN KEY (emprestimo_id) REFERENCES emprestimo(id) ON DELETE RESTRICT
) ENGINE=InnoDB;
