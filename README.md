# Análise de Vendas, Retenção (RFM) e Eficiência Logística em E-commerce (BigQuery + Google Sheets)

![Google BigQuery](https://img.shields.io/badge/Google_BigQuery-669DF6?style=for-the-badge&logo=googlebigquery&logoColor=white)
![GoogleSQL](https://img.shields.io/badge/SQL_(GoogleSQL)-025E8C?style=for-the-badge&logo=googlecloud&logoColor=white)
![Google Sheets](https://img.shields.io/badge/Google_Sheets-34A853?style=for-the-badge&logo=google-sheets&logoColor=white)

Projeto completo de **Análise de Dados usando exclusivamente Google BigQuery (GoogleSQL) e Google Sheets**, investigando 24 meses de operação (2024–2025) de um e-commerce brasileiro multirregional, com **2.882 pedidos**, **680 clientes**, **31 produtos** e **2.103 avaliações**.

O projeto demonstra o fluxo real usado por analistas de dados em empresas orientadas a dados: **modelagem e otimização no BigQuery → auditoria de qualidade → consultas analíticas → camada de Views → painel executivo dinâmico no Google Sheets**.

---

## 🔄 Arquitetura da Solução

```mermaid
flowchart LR
    A["CSVs Brutos (data/raw)"] --> B["BigQuery: Tabelas Particionadas e Clusterizadas"]
    B --> C["Auditoria de Qualidade + Queries Analíticas (GoogleSQL)"]
    C --> D["Views Analíticas (vw_sheets_*)"]
    D --> E["Google Sheets (Painel Executivo, Fórmulas e Gráficos)"]
```

---

## 🎯 Perguntas de Negócio Respondidas

1. **Crescimento e Sazonalidade:** Quanto a operação cresceu de 2024 para 2025 (YoY) e como evoluem receita, margem e ticket médio mês a mês (MoM e YTD)?
2. **Receita vs. Rentabilidade:** As categorias que mais faturam são as que geram mais lucro bruto? Quais produtos compõem a Curva ABC?
3. **Retenção e Canais de Aquisição:** Quais canais trazem clientes com maior LTV e taxa de recompra? Como segmentar a base com **RFM** para priorizar campanhas de CRM?
4. **Logística e Satisfação:** Quais regiões concentram os atrasos de entrega e qual é o impacto direto do atraso na nota média dos clientes?

---

## 🗂️ Modelo Relacional no BigQuery (`ecommerce_analytics`)

```mermaid
erDiagram
    clientes ||--o{ pedidos : realiza
    pedidos ||--|{ itens_pedido : contem
    produtos ||--o{ itens_pedido : compoe
    pedidos ||--o| avaliacoes : recebe

    clientes {
        int64 cliente_id
        string nome
        string cidade
        string estado
        string regiao
        string canal_aquisicao
        date data_cadastro
    }
    produtos {
        int64 produto_id
        string nome_produto
        string categoria
        numeric preco_unitario
        numeric custo_unitario
    }
    pedidos {
        int64 pedido_id
        int64 cliente_id
        date data_pedido
        string status
        string metodo_pagamento
        numeric valor_frete
        date data_entrega_prevista
        date data_entrega_real
    }
    itens_pedido {
        int64 item_id
        int64 pedido_id
        int64 produto_id
        int64 quantidade
        numeric preco_venda_unitario
        float64 desconto_pct
    }
    avaliacoes {
        int64 avaliacao_id
        int64 pedido_id
        int64 nota
        date data_avaliacao
    }
```

> **Boas práticas de BigQuery aplicadas:** A tabela `pedidos` utiliza `PARTITION BY DATE_TRUNC(data_pedido, MONTH)` e `CLUSTER BY status, cliente_id` para reduzir bytes escaneados em consultas por período e status. Antes dos cálculos financeiros (`sql/01_schema_bigquery_e_validacao.sql`), foi validada a integridade referencial (0 registros inconsistentes) e definido o filtro `status = 'Entregue'` (**87,86%** dos pedidos; 6,59% cancelados e 5,55% devolvidos).

---

## 📊 Principais Resultados e Insights

### 1. Crescimento Anual (2024 vs. 2025)

| Ano | Pedidos Entregues | Clientes Ativos | Receita Líquida (R$) | Lucro Bruto (R$) | Margem Bruta | Ticket Médio (R$) | Crescimento YoY |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **2024** | 1.119 | 287 | 396.160,60 | 145.194,61 | 36,65% | 354,03 | — |
| **2025** | 1.413 | 468 | 501.504,59 | 190.204,58 | 37,93% | 354,92 | **+26,59%** |

- A receita cresceu **+26,59% YoY** com expansão de **+1,28 p.p.** na margem bruta, impulsionada pelo aumento de clientes ativos (+63,1%) com ticket médio estável (~R$ 354).
- **Cartão de Crédito** (54,33%) e **PIX** (32,17%) concentram **86,50%** da receita líquida.

---

### 2. Receita vs. Lucro Bruto por Categoria

| Categoria | Receita Líquida (R$) | Share Receita | Lucro Bruto (R$) | Share Lucro | Margem Bruta |
| :--- | ---: | ---: | ---: | ---: | ---: |
| **Eletrônicos** | 298.259,23 | **33,23%** | 62.213,23 | 18,55% | **20,86%** |
| **Casa & Decoração** | 166.992,17 | 18,60% | **80.943,17** | **24,13%** | **48,47%** |
| **Esportes & Lazer** | 121.624,56 | 13,55% | 50.895,56 | 15,17% | 41,85% |
| **Beleza & Cuidados** | 116.154,63 | 12,94% | 60.479,63 | 18,03% | **52,07%** |
| **Moda** | 105.064,76 | 11,70% | 43.509,76 | 12,97% | 41,41% |
| **Escritório** | 89.569,85 | 9,98% | 37.357,85 | 11,14% | 41,71% |

- **Insight-chave:** *Eletrônicos* lidera em faturamento (**33,23%**), mas opera com margem de **20,86%**. Já **Casa & Decoração** entrega **30% mais lucro bruto** com pouco mais da metade da receita, e **Beleza & Cuidados** gera quase o mesmo lucro de Eletrônicos com menos de 40% do faturamento.
- No **Top 10 produtos por lucro bruto** (filtrado com `DENSE_RANK()` + `QUALIFY`), 5 são de *Casa & Decoração* e 2 de *Beleza & Cuidados*.

---

### 3. Canais de Aquisição e Segmentação RFM

| Canal de Aquisição | Clientes Ativos | Pedidos / Cliente | Taxa de Recompra | LTV Médio (R$) | Receita Total (R$) |
| :--- | ---: | ---: | ---: | ---: | ---: |
| **Indicação** | 68 | 5,97 | 70,59% | **2.031,12** | 138.116,27 |
| **Busca Orgânica** | 152 | 5,74 | **84,87%** | **1.930,64** | 293.456,79 |
| **Redes Sociais** | 103 | 4,14 | 75,73% | 1.560,19 | 160.699,33 |
| **E-mail Marketing** | 50 | 4,10 | 80,00% | 1.434,47 | 71.723,26 |
| **Anúncios Pagos** | 167 | 3,72 | **65,87%** | **1.399,22** | 233.669,53 |

| Segmento RFM | Clientes | % Base | Recência Média (dias) | Frequência Média | LTV Médio (R$) | Share Receita |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| **Campeões** | 151 | 27,96% | 34,7 | 10,03 | 3.666,45 | **61,67%** |
| **Fiéis em Atenção** | 65 | 12,04% | 152,0 | 6,05 | 2.040,52 | 14,78% |
| **Em Risco (Alto Valor)** | 56 | 10,37% | 369,6 | 3,50 | 1.473,41 | 9,19% |
| **Hibernando / Baixo Valor** | 162 | 30,00% | 277,5 | 1,64 | 469,42 | 8,47% |
| **Novos / Potenciais** | 106 | 19,63% | 44,1 | 1,55 | 498,51 | 5,89% |

- **Insight-chave:** *Anúncios Pagos* traz o maior volume de clientes (167), mas apresenta o **menor LTV** (R$ 1.399) e a menor recompra (65,87%), enquanto *Indicação* e *Busca Orgânica* entregam até **+45% mais valor por cliente**.
- **Oportunidade de CRM:** *Fiéis em Atenção* (65 clientes) e *Em Risco — Alto Valor* (56 clientes) somam **R$ 215,1 mil em receita histórica** e são prioridade imediata para reativação.

---

### 4. Logística e Impacto na Satisfação

| Status da Entrega | Pedidos Avaliados | Nota Média (1–5) | Promotores (Notas 4–5) | Detratores (Notas 1–2) |
| :--- | ---: | ---: | ---: | ---: |
| **No prazo** | 1.749 | **4,40** | **87,76%** | 5,09% |
| **Atrasado** | 245 | **2,32** | 16,33% | **60,41%** |

- **Gargalo regional:** **Norte (29,47%)** e **Nordeste (21,43%)** sofrem taxas de atraso até **3,6x maiores** que **Sul (8,09%)** e **Sudeste (9,29%)**.
- **Efeito degrau do SLA:** Mesmo atrasos curtos (**1 a 3 dias**) já derrubam a nota média de **4,40** para **2,33**, mostrando que cumprir o prazo prometido no checkout é decisivo para a satisfação.

---

## 💡 Recomendações de Negócio

1. **Rebalancear campanhas e vitrine por margem:** Criar kits e cross-sell de *Casa & Decoração* e *Beleza & Cuidados* para compradores de *Eletrônicos*, aumentando o lucro bruto sem depender de descontos agressivos.
2. **Programa de Indicação + reativação RFM:** Ativar programa de indicação junto aos **151 Campeões** e campanhas segmentadas (cupom / frete grátis) para os **121 clientes** de *Fiéis em Atenção* e *Em Risco (Alto Valor)*.
3. **Revisão de SLA no Norte e Nordeste:** Recalibrar a estimativa de prazo no checkout para evitar quebras curtas de 1–3 dias e renegociar malha/transportadoras nessas duas regiões.

---

## 🛠️ Habilidades Demonstradas

### Google BigQuery (GoogleSQL)
- **Modelagem e otimização de custo:** `CREATE SCHEMA`, `PARTITION BY DATE_TRUNC(...)`, `CLUSTER BY`.
- **Qualidade e robustez:** `SAFE_DIVIDE()`, `COUNTIF()`, `IF()`, auditoria de chaves e datas.
- **Análise avançada:** CTEs encadeadas (`WITH`), `DATE_DIFF()`, `FORMAT_DATE()`, `EXTRACT()`, `LAG()` (YoY/MoM), `SUM() OVER` (YTD e Pareto), `DENSE_RANK()` + `QUALIFY` e `NTILE(4)` (RFM).
- **Camada de consumo:** `CREATE OR REPLACE VIEW` (`sql/06_views_google_sheets.sql`) pronta para *Connected Sheets*.

### Google Sheets
- **Painel online (Google Sheets):** [Abrir Painel Executivo no Google Sheets →](https://docs.google.com/spreadsheets/d/1TQUduP_2DZN10fCO8TWT8jeXAocUZOGzl4VOh4TIAyk/edit)
- **Versão para download/importação** ([`sheets/painel_ecommerce_google_sheets.xlsx`](sheets/painel_ecommerce_google_sheets.xlsx), pronta para importar via *Arquivo → Importar*), estruturada em **5 abas**:
  1. `Resumo_Executivo` — KPIs 2024 vs. 2025, YoY e diagnósticos guiados por fórmulas.
  2. `Evolucao_Mensal` — Série de 24 meses com MoM, acumulado YTD e gráfico de evolução.
  3. `Categorias_e_Margem` — Comparativo de receita vs. lucro bruto por categoria com gráfico.
  4. `Canais_e_RFM` — LTV por canal, segmentação RFM e regra automatizada de ação de CRM.
  5. `Logistica_SLA` — SLA regional, impacto do atraso na nota e gráfico de atrasos por região.
- **Fórmulas aplicadas:** `SOMASE`, `SOMASES`, `SEERRO`, `ÍNDICE` + `CORRESP`, `SE`, `MÉDIA` e `SOMA`.

---

## 📁 Estrutura do Repositório

```text
sql-analise-vendas-ecommerce/
├── data/
│   └── raw/                                     # CSVs para carga direta no BigQuery Sandbox
│       ├── avaliacoes.csv
│       ├── clientes.csv
│       ├── itens_pedido.csv
│       ├── pedidos.csv
│       └── produtos.csv
├── sheets/
│   ├── guia_bigquery_google_sheets.md           # Passo a passo BigQuery Sandbox + Google Sheets
│   └── painel_ecommerce_google_sheets.xlsx      # Planilha executiva pronta para importar no Google Sheets
├── sql/
│   ├── 01_schema_bigquery_e_validacao.sql       # DDL BigQuery (partição + cluster) e Data Quality
│   ├── 02_kpis_e_evolucao_mensal.sql            # KPIs YoY, evolução MoM, acumulado YTD e pagamentos
│   ├── 03_performance_produtos_regioes.sql      # Margem por categoria, Curva ABC, Top 10 (QUALIFY) e regiões
│   ├── 04_retencao_e_segmentacao_rfm.sql        # Recorrência, LTV por canal e segmentação RFM (NTILE)
│   ├── 05_eficiencia_logistica.sql              # SLA regional (DATE_DIFF/COUNTIF) e impacto na nota
│   └── 06_views_google_sheets.sql               # Views prontas para Connected Sheets / Google Sheets
└── README.md
```

---

## ▶️ Como Reproduzir (BigQuery Sandbox + Google Sheets)

O passo a passo completo — gratuito e sem necessidade de cartão de crédito ou instalação local — está em [`sheets/guia_bigquery_google_sheets.md`](sheets/guia_bigquery_google_sheets.md):

1. Crie o dataset `ecommerce_analytics` no **BigQuery Sandbox** e suba os 5 CSVs de `data/raw/`.
2. Execute os scripts `01` a `06` da pasta `sql/` no **BigQuery Studio**.
3. Importe [`sheets/painel_ecommerce_google_sheets.xlsx`](sheets/painel_ecommerce_google_sheets.xlsx) no **Google Sheets** (*Arquivo → Importar*) ou conecte diretamente as *Views* `vw_sheets_*` via **Connected Sheets**.

---

**Autor:** Fernando Alves Guimarães Monteiro — [LinkedIn](https://www.linkedin.com/in/fernando-alves-guimar%C3%A3es-monteiro-838608233) · [E-mail](mailto:alves.fernando.gm@gmail.com) · [GitHub](https://github.com/freaxalves-hub)
