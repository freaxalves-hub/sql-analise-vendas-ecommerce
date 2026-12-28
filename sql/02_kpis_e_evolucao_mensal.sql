-- ============================================================================
-- 02. KPIs EXECUTIVOS, EVOLUÇÃO MENSAL E MEIOS DE PAGAMENTO (BIGQUERY)
-- Regra de negócio: métricas financeiras consideram apenas pedidos com
-- status = 'Entregue' (receita líquida = quantidade * preço * (1 - desconto)).
-- ============================================================================

-- 1. Visão executiva consolidada por ano (2024 vs. 2025) e crescimento YoY
WITH base_itens AS (
  SELECT
    p.pedido_id,
    p.cliente_id,
    EXTRACT(YEAR FROM p.data_pedido) AS ano,
    i.quantidade,
    CAST(i.quantidade * i.preco_venda_unitario AS FLOAT64) * (1 - i.desconto_pct) AS receita_liquida,
    CAST(i.quantidade * pr.custo_unitario AS FLOAT64) AS custo_total
  FROM `ecommerce_analytics.pedidos` AS p
  INNER JOIN `ecommerce_analytics.itens_pedido` AS i
    ON p.pedido_id = i.pedido_id
  INNER JOIN `ecommerce_analytics.produtos` AS pr
    ON i.produto_id = pr.produto_id
  WHERE p.status = 'Entregue'
),
resumo_anual AS (
  SELECT
    ano,
    COUNT(DISTINCT pedido_id) AS pedidos_entregues,
    COUNT(DISTINCT cliente_id) AS clientes_ativos,
    SUM(quantidade) AS unidades_vendidas,
    ROUND(SUM(receita_liquida), 2) AS receita_liquida,
    ROUND(SUM(receita_liquida - custo_total), 2) AS lucro_bruto,
    ROUND(100 * SAFE_DIVIDE(SUM(receita_liquida - custo_total), SUM(receita_liquida)), 2) AS margem_bruta_pct,
    ROUND(SAFE_DIVIDE(SUM(receita_liquida), COUNT(DISTINCT pedido_id)), 2) AS ticket_medio
  FROM base_itens
  GROUP BY ano
)
SELECT
  ano,
  pedidos_entregues,
  clientes_ativos,
  unidades_vendidas,
  receita_liquida,
  lucro_bruto,
  margem_bruta_pct,
  ticket_medio,
  ROUND(
    100 * SAFE_DIVIDE(
      receita_liquida - LAG(receita_liquida) OVER (ORDER BY ano),
      LAG(receita_liquida) OVER (ORDER BY ano)
    ),
    2
  ) AS crescimento_receita_yoy_pct
FROM resumo_anual
ORDER BY ano;

-- 2. Evolução mensal de receita, variação MoM (%) e acumulado no ano (YTD)
WITH receita_mensal AS (
  SELECT
    EXTRACT(YEAR FROM p.data_pedido) AS ano,
    DATE_TRUNC(p.data_pedido, MONTH) AS mes_ref,
    FORMAT_DATE('%Y-%m', p.data_pedido) AS ano_mes,
    COUNT(DISTINCT p.pedido_id) AS pedidos,
    ROUND(
      SUM(CAST(i.quantidade * i.preco_venda_unitario AS FLOAT64) * (1 - i.desconto_pct)),
      2
    ) AS receita_liquida,
    ROUND(
      SAFE_DIVIDE(
        SUM(CAST(i.quantidade * i.preco_venda_unitario AS FLOAT64) * (1 - i.desconto_pct)),
        COUNT(DISTINCT p.pedido_id)
      ),
      2
    ) AS ticket_medio
  FROM `ecommerce_analytics.pedidos` AS p
  INNER JOIN `ecommerce_analytics.itens_pedido` AS i
    ON p.pedido_id = i.pedido_id
  WHERE p.status = 'Entregue'
  GROUP BY ano, mes_ref, ano_mes
)
SELECT
  ano_mes,
  pedidos,
  receita_liquida,
  ticket_medio,
  ROUND(
    100 * SAFE_DIVIDE(
      receita_liquida - LAG(receita_liquida) OVER (ORDER BY mes_ref),
      LAG(receita_liquida) OVER (ORDER BY mes_ref)
    ),
    2
  ) AS variacao_mom_pct,
  ROUND(
    SUM(receita_liquida) OVER (PARTITION BY ano ORDER BY mes_ref),
    2
  ) AS receita_acumulada_ano
FROM receita_mensal
ORDER BY mes_ref;

-- 3. Desempenho por método de pagamento
WITH pedidos_valor AS (
  SELECT
    p.pedido_id,
    p.metodo_pagamento,
    SUM(CAST(i.quantidade * i.preco_venda_unitario AS FLOAT64) * (1 - i.desconto_pct)) AS valor_pedido
  FROM `ecommerce_analytics.pedidos` AS p
  INNER JOIN `ecommerce_analytics.itens_pedido` AS i
    ON p.pedido_id = i.pedido_id
  WHERE p.status = 'Entregue'
  GROUP BY p.pedido_id, p.metodo_pagamento
)
SELECT
  metodo_pagamento,
  COUNT(*) AS qtd_pedidos,
  ROUND(100 * SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()), 2) AS pct_pedidos,
  ROUND(SUM(valor_pedido), 2) AS receita_liquida,
  ROUND(100 * SAFE_DIVIDE(SUM(valor_pedido), SUM(SUM(valor_pedido)) OVER ()), 2) AS pct_receita,
  ROUND(AVG(valor_pedido), 2) AS ticket_medio
FROM pedidos_valor
GROUP BY metodo_pagamento
ORDER BY receita_liquida DESC;
