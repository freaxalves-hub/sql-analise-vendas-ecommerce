-- ============================================================================
-- 01. SCHEMA RELACIONAL E VALIDAÇÃO DE QUALIDADE DOS DADOS
-- Projeto: Análise de Vendas, Retenção e Logística em E-commerce (SQL)
-- Autor: Fernando Alves Guimarães Monteiro
-- Dialeto: SQLite (compatível com sintaxe padrão ANSI SQL)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- PARTE A: DEFINIÇÃO DAS TABELAS (DDL)
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS clientes (
    cliente_id      INTEGER PRIMARY KEY,
    nome            TEXT NOT NULL,
    cidade          TEXT NOT NULL,
    estado          TEXT NOT NULL,
    regiao          TEXT NOT NULL,
    canal_aquisicao TEXT NOT NULL,
    data_cadastro   DATE NOT NULL
);

CREATE TABLE IF NOT EXISTS produtos (
    produto_id      INTEGER PRIMARY KEY,
    nome_produto    TEXT NOT NULL,
    categoria       TEXT NOT NULL,
    preco_unitario  REAL NOT NULL CHECK (preco_unitario > 0),
    custo_unitario  REAL NOT NULL CHECK (custo_unitario > 0)
);

CREATE TABLE IF NOT EXISTS pedidos (
    pedido_id             INTEGER PRIMARY KEY,
    cliente_id            INTEGER NOT NULL,
    data_pedido           DATE NOT NULL,
    status                TEXT NOT NULL CHECK (status IN ('Entregue', 'Cancelado', 'Devolvido')),
    metodo_pagamento      TEXT NOT NULL,
    valor_frete           REAL NOT NULL CHECK (valor_frete >= 0),
    data_entrega_prevista DATE,
    data_entrega_real     DATE,
    FOREIGN KEY (cliente_id) REFERENCES clientes(cliente_id)
);

CREATE TABLE IF NOT EXISTS itens_pedido (
    item_id              INTEGER PRIMARY KEY,
    pedido_id            INTEGER NOT NULL,
    produto_id           INTEGER NOT NULL,
    quantidade           INTEGER NOT NULL CHECK (quantidade > 0),
    preco_venda_unitario REAL NOT NULL CHECK (preco_venda_unitario > 0),
    desconto_pct         REAL NOT NULL DEFAULT 0 CHECK (desconto_pct >= 0 AND desconto_pct <= 0.5),
    FOREIGN KEY (pedido_id) REFERENCES pedidos(pedido_id),
    FOREIGN KEY (produto_id) REFERENCES produtos(produto_id)
);

CREATE TABLE IF NOT EXISTS avaliacoes (
    avaliacao_id   INTEGER PRIMARY KEY,
    pedido_id      INTEGER NOT NULL UNIQUE,
    nota           INTEGER NOT NULL CHECK (nota BETWEEN 1 AND 5),
    data_avaliacao DATE NOT NULL,
    FOREIGN KEY (pedido_id) REFERENCES pedidos(pedido_id)
);

CREATE INDEX IF NOT EXISTS idx_pedidos_cliente ON pedidos(cliente_id);
CREATE INDEX IF NOT EXISTS idx_pedidos_data ON pedidos(data_pedido);
CREATE INDEX IF NOT EXISTS idx_itens_pedido ON itens_pedido(pedido_id);
CREATE INDEX IF NOT EXISTS idx_itens_produto ON itens_pedido(produto_id);

-- ----------------------------------------------------------------------------
-- PARTE B: AUDITORIA E QUALIDADE DOS DADOS (DATA QUALITY CHECKS)
-- ----------------------------------------------------------------------------

-- 1. Volumetria geral de cada tabela
SELECT 'clientes' AS tabela, COUNT(*) AS total_registros FROM clientes
UNION ALL
SELECT 'produtos', COUNT(*) FROM produtos
UNION ALL
SELECT 'pedidos', COUNT(*) FROM pedidos
UNION ALL
SELECT 'itens_pedido', COUNT(*) FROM itens_pedido
UNION ALL
SELECT 'avaliacoes', COUNT(*) FROM avaliacoes;

-- 2. Período coberto pela base de pedidos
SELECT
    MIN(data_pedido) AS primeiro_pedido,
    MAX(data_pedido) AS ultimo_pedido,
    COUNT(DISTINCT strftime('%Y-%m', data_pedido)) AS meses_distintos
FROM pedidos;

-- 3. Distribuição de pedidos por status (essencial para definir o filtro de receita líquida)
SELECT
    status,
    COUNT(*) AS qtd_pedidos,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_pedidos
FROM pedidos
GROUP BY status
ORDER BY qtd_pedidos DESC;

-- 4. Checagem de integridade: pedidos sem itens, preços abaixo do custo ou datas incoerentes
SELECT
    (SELECT COUNT(*) FROM pedidos p
     LEFT JOIN itens_pedido i ON p.pedido_id = i.pedido_id
     WHERE i.item_id IS NULL) AS pedidos_sem_itens,
    (SELECT COUNT(*) FROM pedidos
     WHERE status = 'Entregue' AND data_entrega_real IS NULL) AS entregues_sem_data,
    (SELECT COUNT(*) FROM pedidos
     WHERE data_entrega_real IS NOT NULL AND data_entrega_real < data_pedido) AS entrega_antes_do_pedido,
    (SELECT COUNT(*) FROM produtos
     WHERE preco_unitario <= custo_unitario) AS produtos_margem_negativa;
