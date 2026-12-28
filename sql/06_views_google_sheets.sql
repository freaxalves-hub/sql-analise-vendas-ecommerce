-- ============================================================================
-- 06. VIEWS ANALÍTICAS PARA CONSUMO NO GOOGLE SHEETS (CONNECTED SHEETS)
-- Objetivo: disponibilizar tabelas prontas e leves no BigQuery para conexão
-- direta no Google Sheets (Dados -> Conectores de dados -> BigQuery) ou
-- exportação em CSV sem reescrever regras de negócio na planilha.
-- ============================================================================

-- View 1: Evolução Mensal de KPIs (Receita, Lucro, Margem, Pedidos, Ticket)
CREATE OR REPLACE VIEW `ecommerce_analytics.vw_sheets_evolucao_mensal` AS
WITH mensal AS (
  SELECT
    EXTRACT(YEAR FROM p.data_pedido) AS ano,
    DATE_TRUNC(p.data_pedido, MONTH) AS mes_ref,
    FORMAT_DATE('%Y-%m', p.data_pedido) AS ano_mes,
    COUNT(DISTINCT p.pedido_id) AS pedidos_entregues,
    COUNT(DISTINCT p.cliente_id) AS clientes_ativos,
    SUM(i.quantidade) AS unidades_vendidas,
    SUM(CAST(i.quantidade * i.preco_venda_unitario AS FLOAT64) * (1 - i.desconto_pct)) AS receita_liquida,
    SUM(CAST(i.quantidade * pr.custo_unitario AS FLOAT64)) AS custo_total
  FROM `ecommerce_analytics.pedidos` AS p
  INNER JOIN `ecommerce_analytics.itens_pedido` AS i
    ON p.pedido_id = i.pedido_id
  INNER JOIN `ecommerce_analytics.produtos` AS pr
    ON i.produto_id = pr.produto_id
  WHERE p.status = 'Entregue'
  GROUP BY ano, mes_ref, ano_mes
)
SELECT
  ano,
  ano_mes,
  pedidos_entregues,
  clientes_ativos,
  unidades_vendidas,
  ROUND(receita_liquida, 2) AS receita_liquida,
  ROUND(receita_liquida - custo_total, 2) AS lucro_bruto,
  ROUND(100 * SAFE_DIVIDE(receita_liquida - custo_total, receita_liquida), 2) AS margem_bruta_pct,
  ROUND(SAFE_DIVIDE(receita_liquida, pedidos_entregues), 2) AS ticket_medio
FROM mensal
ORDER BY mes_ref;

-- View 2: Performance de Categorias (Receita vs. Rentabilidade)
CREATE OR REPLACE VIEW `ecommerce_analytics.vw_sheets_categorias_margem` AS
SELECT
  pr.categoria,
  COUNT(DISTINCT p.pedido_id) AS pedidos_entregues,
  SUM(i.quantidade) AS unidades_vendidas,
  ROUND(
    SUM(CAST(i.quantidade * i.preco_venda_unitario AS FLOAT64) * (1 - i.desconto_pct)),
    2
  ) AS receita_liquida,
  ROUND(
    SUM(
      CAST(i.quantidade AS FLOAT64) * (
        CAST(i.preco_venda_unitario AS FLOAT64) * (1 - i.desconto_pct)
        - CAST(pr.custo_unitario AS FLOAT64)
      )
    ),
    2
  ) AS lucro_bruto
FROM `ecommerce_analytics.pedidos` AS p
INNER JOIN `ecommerce_analytics.itens_pedido` AS i
  ON p.pedido_id = i.pedido_id
INNER JOIN `ecommerce_analytics.produtos` AS pr
  ON i.produto_id = pr.produto_id
WHERE p.status = 'Entregue'
GROUP BY pr.categoria;

-- View 3: Segmentação RFM pronta para priorização de CRM no Google Sheets
CREATE OR REPLACE VIEW `ecommerce_analytics.vw_sheets_rfm_segmentos` AS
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
scores AS (
  SELECT
    *,
    NTILE(4) OVER (ORDER BY recencia_dias DESC) AS r_score,
    NTILE(4) OVER (ORDER BY frequencia ASC, valor_monetario ASC) AS f_score,
    NTILE(4) OVER (ORDER BY valor_monetario ASC) AS m_score
  FROM metricas_rfm
)
SELECT
  CASE
    WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Campeões'
    WHEN f_score >= 3 AND r_score = 2 THEN 'Fiéis em Atenção'
    WHEN r_score >= 3 AND f_score <= 2 THEN 'Novos / Potenciais'
    WHEN r_score = 1 AND (f_score >= 3 OR m_score >= 3) THEN 'Em Risco (Alto Valor)'
    ELSE 'Hibernando / Baixo Valor'
  END AS segmento_rfm,
  COUNT(*) AS qtd_clientes,
  ROUND(AVG(recencia_dias), 1) AS recencia_media_dias,
  ROUND(AVG(frequencia), 2) AS freq_media_pedidos,
  ROUND(AVG(valor_monetario), 2) AS ltv_medio,
  ROUND(SUM(valor_monetario), 2) AS receita_segmento
FROM scores
GROUP BY segmento_rfm;

-- View 4: SLA Logístico e Satisfação por Região
CREATE OR REPLACE VIEW `ecommerce_analytics.vw_sheets_logistica_regiao` AS
SELECT
  c.regiao,
  COUNT(*) AS pedidos_entregues,
  ROUND(AVG(DATE_DIFF(p.data_entrega_prevista, p.data_pedido, DAY)), 1) AS prazo_previsto_medio,
  ROUND(AVG(DATE_DIFF(p.data_entrega_real, p.data_pedido, DAY)), 1) AS prazo_real_medio,
  COUNTIF(p.data_entrega_real > p.data_entrega_prevista) AS pedidos_atrasados,
  ROUND(AVG(a.nota), 2) AS nota_media
FROM `ecommerce_analytics.pedidos` AS p
INNER JOIN `ecommerce_analytics.clientes` AS c
  ON p.cliente_id = c.cliente_id
LEFT JOIN `ecommerce_analytics.avaliacoes` AS a
  ON p.pedido_id = a.pedido_id
WHERE p.status = 'Entregue'
GROUP BY c.regiao;
