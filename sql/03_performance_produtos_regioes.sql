-- ============================================================================
-- 03. PERFORMANCE POR CATEGORIA, PRODUTOS (CURVA ABC) E REGIÕES
-- Objetivo: contrastar volume de faturamento vs. rentabilidade (margem bruta)
-- e identificar concentração de receita em produtos e geografias.
-- ============================================================================

-- 1. Receita vs. Lucro Bruto por categoria de produto
WITH categoria_base AS (
    SELECT
        pr.categoria,
        COUNT(DISTINCT p.pedido_id) AS pedidos,
        SUM(i.quantidade) AS unidades_vendidas,
        SUM(i.quantidade * i.preco_venda_unitario * (1.0 - i.desconto_pct)) AS receita_liquida,
        SUM(i.quantidade * pr.custo_unitario) AS custo_total
    FROM pedidos p
    INNER JOIN itens_pedido i ON p.pedido_id = i.pedido_id
    INNER JOIN produtos pr ON i.produto_id = pr.produto_id
    WHERE p.status = 'Entregue'
    GROUP BY pr.categoria
)
SELECT
    categoria,
    pedidos,
    unidades_vendidas,
    ROUND(receita_liquida, 2) AS receita_liquida,
    ROUND(100.0 * receita_liquida / SUM(receita_liquida) OVER (), 2) AS share_receita_pct,
    ROUND(receita_liquida - custo_total, 2) AS lucro_bruto,
    ROUND(100.0 * (receita_liquida - custo_total) / SUM(receita_liquida - custo_total) OVER (), 2) AS share_lucro_pct,
    ROUND(100.0 * (receita_liquida - custo_total) / receita_liquida, 2) AS margem_bruta_pct
FROM categoria_base
ORDER BY receita_liquida DESC;

-- 2. Curva ABC (Pareto) dos produtos por receita acumulada
WITH produto_receita AS (
    SELECT
        pr.produto_id,
        pr.nome_produto,
        pr.categoria,
        SUM(i.quantidade) AS unidades,
        ROUND(SUM(i.quantidade * i.preco_venda_unitario * (1.0 - i.desconto_pct)), 2) AS receita_liquida,
        ROUND(SUM(i.quantidade * (i.preco_venda_unitario * (1.0 - i.desconto_pct) - pr.custo_unitario)), 2) AS lucro_bruto
    FROM pedidos p
    INNER JOIN itens_pedido i ON p.pedido_id = i.pedido_id
    INNER JOIN produtos pr ON i.produto_id = pr.produto_id
    WHERE p.status = 'Entregue'
    GROUP BY pr.produto_id, pr.nome_produto, pr.categoria
),
pareto AS (
    SELECT
        *,
        ROUND(
            100.0 * SUM(receita_liquida) OVER (ORDER BY receita_liquida DESC, produto_id)
            / SUM(receita_liquida) OVER (),
            2
        ) AS receita_acumulada_pct
    FROM produto_receita
)
SELECT
    CASE
        WHEN receita_acumulada_pct <= 70 THEN 'Classe A (até 70%)'
        WHEN receita_acumulada_pct <= 90 THEN 'Classe B (70%-90%)'
        ELSE 'Classe C (90%-100%)'
    END AS classe_abc,
    COUNT(*) AS qtd_produtos,
    ROUND(SUM(receita_liquida), 2) AS receita_classe,
    ROUND(100.0 * SUM(receita_liquida) / (SELECT SUM(receita_liquida) FROM pareto), 2) AS share_receita_pct,
    ROUND(SUM(lucro_bruto), 2) AS lucro_classe
FROM pareto
GROUP BY classe_abc
ORDER BY classe_abc;

-- 3. Top 10 produtos por Lucro Bruto gerado
WITH prod_lucro AS (
    SELECT
        pr.nome_produto,
        pr.categoria,
        SUM(i.quantidade) AS unidades_vendidas,
        ROUND(SUM(i.quantidade * i.preco_venda_unitario * (1.0 - i.desconto_pct)), 2) AS receita_liquida,
        ROUND(SUM(i.quantidade * (i.preco_venda_unitario * (1.0 - i.desconto_pct) - pr.custo_unitario)), 2) AS lucro_bruto
    FROM pedidos p
    INNER JOIN itens_pedido i ON p.pedido_id = i.pedido_id
    INNER JOIN produtos pr ON i.produto_id = pr.produto_id
    WHERE p.status = 'Entregue'
    GROUP BY pr.produto_id, pr.nome_produto, pr.categoria
)
SELECT
    DENSE_RANK() OVER (ORDER BY lucro_bruto DESC) AS ranking,
    nome_produto,
    categoria,
    unidades_vendidas,
    receita_liquida,
    lucro_bruto,
    ROUND(100.0 * lucro_bruto / receita_liquida, 2) AS margem_bruta_pct
FROM prod_lucro
ORDER BY ranking
LIMIT 10;

-- 4. Desempenho comercial por Região
WITH pedidos_regiao AS (
    SELECT
        c.regiao,
        p.pedido_id,
        p.cliente_id,
        p.valor_frete,
        SUM(i.quantidade * i.preco_venda_unitario * (1.0 - i.desconto_pct)) AS valor_pedido
    FROM pedidos p
    INNER JOIN clientes c ON p.cliente_id = c.cliente_id
    INNER JOIN itens_pedido i ON p.pedido_id = i.pedido_id
    WHERE p.status = 'Entregue'
    GROUP BY c.regiao, p.pedido_id, p.cliente_id, p.valor_frete
)
SELECT
    regiao,
    COUNT(DISTINCT cliente_id) AS clientes_ativos,
    COUNT(*) AS pedidos_entregues,
    ROUND(SUM(valor_pedido), 2) AS receita_liquida,
    ROUND(100.0 * SUM(valor_pedido) / SUM(SUM(valor_pedido)) OVER (), 2) AS share_receita_pct,
    ROUND(AVG(valor_pedido), 2) AS ticket_medio,
    ROUND(AVG(valor_frete), 2) AS frete_medio
FROM pedidos_regiao
GROUP BY regiao
ORDER BY receita_liquida DESC;
