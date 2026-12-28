-- ============================================================================
-- 05. EFICIÊNCIA LOGÍSTICA E IMPACTO NA SATISFAÇÃO (BIGQUERY)
-- Objetivo: medir taxa de atraso por região usando DATE_DIFF e COUNTIF, e
-- quantificar como atrasos derrubam a nota média e elevam detratores (1 e 2).
-- ============================================================================

-- 1. SLA de entrega e taxa de atraso por Região
WITH entregas AS (
  SELECT
    p.pedido_id,
    c.regiao,
    DATE_DIFF(p.data_entrega_real, p.data_pedido, DAY) AS lead_time_real_dias,
    DATE_DIFF(p.data_entrega_prevista, p.data_pedido, DAY) AS lead_time_previsto_dias,
    p.data_entrega_real > p.data_entrega_prevista AS atrasado,
    a.nota
  FROM `ecommerce_analytics.pedidos` AS p
  INNER JOIN `ecommerce_analytics.clientes` AS c
    ON p.cliente_id = c.cliente_id
  LEFT JOIN `ecommerce_analytics.avaliacoes` AS a
    ON p.pedido_id = a.pedido_id
  WHERE p.status = 'Entregue'
)
SELECT
  regiao,
  COUNT(*) AS pedidos_entregues,
  ROUND(AVG(lead_time_previsto_dias), 1) AS prazo_previsto_medio,
  ROUND(AVG(lead_time_real_dias), 1) AS prazo_real_medio,
  COUNTIF(atrasado) AS pedidos_atrasados,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(atrasado), COUNT(*)), 2) AS taxa_atraso_pct,
  ROUND(AVG(nota), 2) AS nota_media
FROM entregas
GROUP BY regiao
ORDER BY taxa_atraso_pct DESC;

-- 2. Impacto direto do atraso na nota média e taxa de detratores (notas 1 e 2)
WITH avaliacoes_logistica AS (
  SELECT
    p.pedido_id,
    IF(p.data_entrega_real <= p.data_entrega_prevista, 'No prazo', 'Atrasado') AS status_entrega,
    a.nota
  FROM `ecommerce_analytics.pedidos` AS p
  INNER JOIN `ecommerce_analytics.avaliacoes` AS a
    ON p.pedido_id = a.pedido_id
  WHERE p.status = 'Entregue'
)
SELECT
  status_entrega,
  COUNT(*) AS pedidos_avaliados,
  ROUND(AVG(nota), 2) AS nota_media,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(nota IN (4, 5)), COUNT(*)), 2) AS pct_promotores_4_5,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(nota IN (1, 2)), COUNT(*)), 2) AS pct_detratores_1_2
FROM avaliacoes_logistica
GROUP BY status_entrega
ORDER BY nota_media DESC;

-- 3. Sensibilidade da avaliação por faixa de dias de atraso
WITH faixas AS (
  SELECT
    CASE
      WHEN p.data_entrega_real <= p.data_entrega_prevista THEN '1. No prazo'
      WHEN DATE_DIFF(p.data_entrega_real, p.data_entrega_prevista, DAY) <= 3 THEN '2. Atraso de 1 a 3 dias'
      WHEN DATE_DIFF(p.data_entrega_real, p.data_entrega_prevista, DAY) <= 6 THEN '3. Atraso de 4 a 6 dias'
      ELSE '4. Atraso de 7+ dias'
    END AS faixa_atraso,
    a.nota
  FROM `ecommerce_analytics.pedidos` AS p
  INNER JOIN `ecommerce_analytics.avaliacoes` AS a
    ON p.pedido_id = a.pedido_id
  WHERE p.status = 'Entregue'
)
SELECT
  faixa_atraso,
  COUNT(*) AS pedidos_avaliados,
  ROUND(AVG(nota), 2) AS nota_media,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(nota IN (1, 2)), COUNT(*)), 2) AS pct_detratores_1_2
FROM faixas
GROUP BY faixa_atraso
ORDER BY faixa_atraso;
