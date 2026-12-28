-- ============================================================================
-- 05. EFICIÊNCIA LOGÍSTICA E IMPACTO NA SATISFAÇÃO (AVALIAÇÕES)
-- Objetivo: medir taxa de atraso por região e quantificar como atrasos
-- derrubam a nota média dos clientes e aumentam detratores (notas 1 e 2).
-- ============================================================================

-- 1. SLA de entrega e taxa de atraso por Região
WITH entregas AS (
    SELECT
        p.pedido_id,
        c.regiao,
        CAST(julianday(p.data_entrega_real) - julianday(p.data_pedido) AS INTEGER) AS lead_time_real_dias,
        CAST(julianday(p.data_entrega_prevista) - julianday(p.data_pedido) AS INTEGER) AS lead_time_previsto_dias,
        CAST(julianday(p.data_entrega_real) - julianday(p.data_entrega_prevista) AS INTEGER) AS dias_atraso,
        CASE WHEN p.data_entrega_real > p.data_entrega_prevista THEN 1 ELSE 0 END AS atrasado,
        a.nota
    FROM pedidos p
    INNER JOIN clientes c ON p.cliente_id = c.cliente_id
    LEFT JOIN avaliacoes a ON p.pedido_id = a.pedido_id
    WHERE p.status = 'Entregue'
)
SELECT
    regiao,
    COUNT(*) AS pedidos_entregues,
    ROUND(AVG(lead_time_previsto_dias), 1) AS prazo_previsto_medio,
    ROUND(AVG(lead_time_real_dias), 1) AS prazo_real_medio,
    SUM(atrasado) AS pedidos_atrasados,
    ROUND(100.0 * SUM(atrasado) / COUNT(*), 2) AS taxa_atraso_pct,
    ROUND(AVG(nota), 2) AS nota_media
FROM entregas
GROUP BY regiao
ORDER BY taxa_atraso_pct DESC;

-- 2. Impacto direto do atraso na nota média e taxa de detratores (notas 1 e 2)
WITH avaliacoes_logistica AS (
    SELECT
        p.pedido_id,
        CASE
            WHEN p.data_entrega_real <= p.data_entrega_prevista THEN 'No prazo'
            ELSE 'Atrasado'
        END AS status_entrega,
        a.nota
    FROM pedidos p
    INNER JOIN avaliacoes a ON p.pedido_id = a.pedido_id
    WHERE p.status = 'Entregue'
)
SELECT
    status_entrega,
    COUNT(*) AS pedidos_avaliados,
    ROUND(AVG(nota), 2) AS nota_media,
    ROUND(100.0 * SUM(CASE WHEN nota IN (4, 5) THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_promotores_4_5,
    ROUND(100.0 * SUM(CASE WHEN nota IN (1, 2) THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_detratores_1_2
FROM avaliacoes_logistica
GROUP BY status_entrega
ORDER BY nota_media DESC;

-- 3. Sensibilidade da avaliação por faixa de dias de atraso
WITH faixas AS (
    SELECT
        CASE
            WHEN julianday(p.data_entrega_real) <= julianday(p.data_entrega_prevista) THEN '1. No prazo'
            WHEN julianday(p.data_entrega_real) - julianday(p.data_entrega_prevista) <= 3 THEN '2. Atraso de 1 a 3 dias'
            WHEN julianday(p.data_entrega_real) - julianday(p.data_entrega_prevista) <= 6 THEN '3. Atraso de 4 a 6 dias'
            ELSE '4. Atraso de 7+ dias'
        END AS faixa_atraso,
        a.nota
    FROM pedidos p
    INNER JOIN avaliacoes a ON p.pedido_id = a.pedido_id
    WHERE p.status = 'Entregue'
)
SELECT
    faixa_atraso,
    COUNT(*) AS pedidos_avaliados,
    ROUND(AVG(nota), 2) AS nota_media,
    ROUND(100.0 * SUM(CASE WHEN nota IN (1, 2) THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_detratores_1_2
FROM faixas
GROUP BY faixa_atraso
ORDER BY faixa_atraso;
