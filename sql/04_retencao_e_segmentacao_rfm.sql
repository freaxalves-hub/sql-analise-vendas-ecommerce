-- ============================================================================
-- 04. RETENÇÃO, LTV POR CANAL DE AQUISIÇÃO E SEGMENTAÇÃO RFM (BIGQUERY)
-- Objetivo: mensurar recorrência, avaliar canais de aquisição e segmentar a
-- base de clientes com RFM (Recency, Frequency, Monetary) usando NTILE(4).
-- ============================================================================

-- 1. Concentração de receita entre compra única (1 pedido) vs. recorrentes (2+)
WITH resumo_cliente AS (
  SELECT
    p.cliente_id,
    COUNT(DISTINCT p.pedido_id) AS qtd_pedidos,
    SUM(CAST(i.quantidade * i.preco_venda_unitario AS FLOAT64) * (1 - i.desconto_pct)) AS receita_cliente
  FROM `ecommerce_analytics.pedidos` AS p
  INNER JOIN `ecommerce_analytics.itens_pedido` AS i
    ON p.pedido_id = i.pedido_id
  WHERE p.status = 'Entregue'
  GROUP BY p.cliente_id
)
SELECT
  CASE
    WHEN qtd_pedidos = 1 THEN '1 pedido (Compra única)'
    WHEN qtd_pedidos BETWEEN 2 AND 4 THEN '2 a 4 pedidos (Recorrente)'
    ELSE '5+ pedidos (Alta frequência)'
  END AS perfil_recorrencia,
  COUNT(*) AS qtd_clientes,
  ROUND(100 * SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()), 2) AS pct_clientes,
  ROUND(SUM(receita_cliente), 2) AS receita_total,
  ROUND(100 * SAFE_DIVIDE(SUM(receita_cliente), SUM(SUM(receita_cliente)) OVER ()), 2) AS pct_receita,
  ROUND(AVG(receita_cliente), 2) AS ltv_medio
FROM resumo_cliente
GROUP BY perfil_recorrencia
ORDER BY ltv_medio DESC;

-- 2. Qualidade dos canais de aquisição (LTV, taxa de recompra e pedidos/cliente)
WITH cliente_canal AS (
  SELECT
    c.cliente_id,
    c.canal_aquisicao,
    COUNT(DISTINCT p.pedido_id) AS qtd_pedidos,
    SUM(CAST(i.quantidade * i.preco_venda_unitario AS FLOAT64) * (1 - i.desconto_pct)) AS receita_cliente
  FROM `ecommerce_analytics.clientes` AS c
  INNER JOIN `ecommerce_analytics.pedidos` AS p
    ON c.cliente_id = p.cliente_id
  INNER JOIN `ecommerce_analytics.itens_pedido` AS i
    ON p.pedido_id = i.pedido_id
  WHERE p.status = 'Entregue'
  GROUP BY c.cliente_id, c.canal_aquisicao
)
SELECT
  canal_aquisicao,
  COUNT(*) AS clientes_ativos,
  ROUND(AVG(qtd_pedidos), 2) AS pedidos_por_cliente,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(qtd_pedidos >= 2), COUNT(*)), 2) AS taxa_recompra_pct,
  ROUND(AVG(receita_cliente), 2) AS ltv_medio,
  ROUND(SUM(receita_cliente), 2) AS receita_total
FROM cliente_canal
GROUP BY canal_aquisicao
ORDER BY ltv_medio DESC;

-- 3. Segmentação RFM (Recency, Frequency, Monetary) com DATE_DIFF e NTILE(4)
-- Data de referência: 2025-12-31 (fechamento do período analisado)
WITH metricas_rfm AS (
  SELECT
    p.cliente_id,
    DATE_DIFF(DATE '2025-12-31', MAX(p.data_pedido), DAY) AS recencia_dias,
    COUNT(DISTINCT p.pedido_id) AS frequencia,
    ROUND(
      SUM(CAST(i.quantidade * i.preco_venda_unitario AS FLOAT64) * (1 - i.desconto_pct)),
      2
    ) AS valor_monetario
  FROM `ecommerce_analytics.pedidos` AS p
  INNER JOIN `ecommerce_analytics.itens_pedido` AS i
    ON p.pedido_id = i.pedido_id
  WHERE p.status = 'Entregue'
  GROUP BY p.cliente_id
),
scores_rfm AS (
  SELECT
    cliente_id,
    recencia_dias,
    frequencia,
    valor_monetario,
    -- Quanto menor a recência (compra mais recente), maior o score (4)
    NTILE(4) OVER (ORDER BY recencia_dias DESC) AS r_score,
    NTILE(4) OVER (ORDER BY frequencia ASC, valor_monetario ASC) AS f_score,
    NTILE(4) OVER (ORDER BY valor_monetario ASC) AS m_score
  FROM metricas_rfm
),
segmentado AS (
  SELECT
    *,
    CASE
      WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Campeões'
      WHEN f_score >= 3 AND r_score = 2 THEN 'Fiéis em Atenção'
      WHEN r_score >= 3 AND f_score <= 2 THEN 'Novos / Potenciais'
      WHEN r_score = 1 AND (f_score >= 3 OR m_score >= 3) THEN 'Em Risco (Alto Valor)'
      ELSE 'Hibernando / Baixo Valor'
    END AS segmento_rfm
  FROM scores_rfm
)
SELECT
  segmento_rfm,
  COUNT(*) AS qtd_clientes,
  ROUND(100 * SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()), 2) AS pct_clientes,
  ROUND(AVG(recencia_dias), 1) AS recencia_media_dias,
  ROUND(AVG(frequencia), 2) AS freq_media_pedidos,
  ROUND(AVG(valor_monetario), 2) AS ltv_medio,
  ROUND(SUM(valor_monetario), 2) AS receita_segmento,
  ROUND(100 * SAFE_DIVIDE(SUM(valor_monetario), SUM(SUM(valor_monetario)) OVER ()), 2) AS share_receita_pct
FROM segmentado
GROUP BY segmento_rfm
ORDER BY receita_segmento DESC;
