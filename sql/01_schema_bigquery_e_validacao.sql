-- ============================================================================
-- 01. SCHEMA NO BIGQUERY (GOOGLESQL) E VALIDAÇÃO DE QUALIDADE DOS DADOS
-- Projeto: Análise de Vendas, Retenção (RFM) e Logística em E-commerce
-- Stack: Google BigQuery (GoogleSQL) + Google Sheets
-- Autor: Fernando Alves Guimarães Monteiro
-- ============================================================================

-- ----------------------------------------------------------------------------
-- PARTE A: CRIAÇÃO DO DATASET E TABELAS (DDL BIGQUERY)
-- Boas práticas aplicadas: particionamento por mês em `pedidos` e
-- clusterização nas colunas mais usadas em filtros e JOINs para reduzir
-- custo de leitura (bytes escaneados) no BigQuery.
-- ----------------------------------------------------------------------------

CREATE SCHEMA IF NOT EXISTS `ecommerce_analytics`
OPTIONS (
  location = "US",
  description = "Dataset analítico de e-commerce brasileiro (2024-2025)"
);

CREATE TABLE IF NOT EXISTS `ecommerce_analytics.clientes` (
  cliente_id      INT64 NOT NULL,
  nome            STRING NOT NULL,
  cidade          STRING NOT NULL,
  estado          STRING NOT NULL,
  regiao          STRING NOT NULL,
  canal_aquisicao STRING NOT NULL,
  data_cadastro   DATE NOT NULL
)
CLUSTER BY regiao, canal_aquisicao;

CREATE TABLE IF NOT EXISTS `ecommerce_analytics.produtos` (
  produto_id      INT64 NOT NULL,
  nome_produto    STRING NOT NULL,
  categoria       STRING NOT NULL,
  preco_unitario  NUMERIC NOT NULL,
  custo_unitario  NUMERIC NOT NULL
)
CLUSTER BY categoria;

CREATE TABLE IF NOT EXISTS `ecommerce_analytics.pedidos` (
  pedido_id             INT64 NOT NULL,
  cliente_id            INT64 NOT NULL,
  data_pedido           DATE NOT NULL,
  status                STRING NOT NULL,
  metodo_pagamento      STRING NOT NULL,
  valor_frete           NUMERIC NOT NULL,
  data_entrega_prevista DATE,
  data_entrega_real     DATE
)
PARTITION BY DATE_TRUNC(data_pedido, MONTH)
CLUSTER BY status, cliente_id;

CREATE TABLE IF NOT EXISTS `ecommerce_analytics.itens_pedido` (
  item_id              INT64 NOT NULL,
  pedido_id            INT64 NOT NULL,
  produto_id           INT64 NOT NULL,
  quantidade           INT64 NOT NULL,
  preco_venda_unitario NUMERIC NOT NULL,
  desconto_pct         FLOAT64 NOT NULL
)
CLUSTER BY pedido_id, produto_id;

CREATE TABLE IF NOT EXISTS `ecommerce_analytics.avaliacoes` (
  avaliacao_id   INT64 NOT NULL,
  pedido_id      INT64 NOT NULL,
  nota           INT64 NOT NULL,
  data_avaliacao DATE NOT NULL
)
CLUSTER BY pedido_id;

-- ----------------------------------------------------------------------------
-- PARTE B: AUDITORIA E QUALIDADE DOS DADOS (DATA QUALITY CHECKS)
-- ----------------------------------------------------------------------------

-- 1. Volumetria geral de cada tabela
SELECT 'clientes' AS tabela, COUNT(*) AS total_registros FROM `ecommerce_analytics.clientes`
UNION ALL
SELECT 'produtos', COUNT(*) FROM `ecommerce_analytics.produtos`
UNION ALL
SELECT 'pedidos', COUNT(*) FROM `ecommerce_analytics.pedidos`
UNION ALL
SELECT 'itens_pedido', COUNT(*) FROM `ecommerce_analytics.itens_pedido`
UNION ALL
SELECT 'avaliacoes', COUNT(*) FROM `ecommerce_analytics.avaliacoes`;

-- 2. Período coberto pela base de pedidos
SELECT
  MIN(data_pedido) AS primeiro_pedido,
  MAX(data_pedido) AS ultimo_pedido,
  COUNT(DISTINCT FORMAT_DATE('%Y-%m', data_pedido)) AS meses_distintos
FROM `ecommerce_analytics.pedidos`;

-- 3. Distribuição de pedidos por status (define a regra de filtro para receita líquida)
SELECT
  status,
  COUNT(*) AS qtd_pedidos,
  ROUND(100 * SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()), 2) AS pct_pedidos
FROM `ecommerce_analytics.pedidos`
GROUP BY status
ORDER BY qtd_pedidos DESC;

-- 4. Checagem de integridade referencial, datas e margens
SELECT
  (
    SELECT COUNT(*)
    FROM `ecommerce_analytics.pedidos` AS p
    LEFT JOIN `ecommerce_analytics.itens_pedido` AS i
      ON p.pedido_id = i.pedido_id
    WHERE i.item_id IS NULL
  ) AS pedidos_sem_itens,
  (
    SELECT COUNTIF(status = 'Entregue' AND data_entrega_real IS NULL)
    FROM `ecommerce_analytics.pedidos`
  ) AS entregues_sem_data,
  (
    SELECT COUNTIF(data_entrega_real IS NOT NULL AND data_entrega_real < data_pedido)
    FROM `ecommerce_analytics.pedidos`
  ) AS entrega_antes_do_pedido,
  (
    SELECT COUNTIF(preco_unitario <= custo_unitario)
    FROM `ecommerce_analytics.produtos`
  ) AS produtos_margem_negativa;
