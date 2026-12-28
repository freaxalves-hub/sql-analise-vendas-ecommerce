# Análise de Vendas, Retenção (RFM) e Eficiência Logística em E-commerce (SQL)

Projeto completo de **Análise de Dados com SQL** investigando 24 meses de operação (2024–2025) de um e-commerce brasileiro multirregional, cobrindo **2.882 pedidos**, **680 clientes**, **31 produtos** e **2.103 avaliações**.

O objetivo vai além de consultar tabelas: o projeto responde a perguntas reais de negócio sobre **crescimento, rentabilidade por categoria, retenção de clientes (RFM), qualidade dos canais de aquisição e impacto de atrasos logísticos na satisfação**.

---

## 🎯 Perguntas de Negócio Respondidas

1. **Crescimento e Sazonalidade:** Quanto a operação cresceu de 2024 para 2025 (YoY) e quais meses concentram o faturamento?
2. **Receita vs. Rentabilidade:** As categorias que mais faturam são as que trazem mais lucro bruto? Quais produtos lideram a Curva ABC?
3. **Retenção e Canais de Aquisição:** Quais canais trazem clientes com maior LTV e taxa de recompra? Como segmentar a base com **RFM** para ações de CRM?
4. **Logística e Experiência do Cliente:** Quais regiões sofrem mais atrasos de entrega e quanto um atraso derruba a nota de avaliação?

---

## 🗂️ Modelo Relacional (Schema)

```mermaid
erDiagram
    clientes ||--o{ pedidos : realiza
    pedidos ||--|{ itens_pedido : contem
    produtos ||--o{ itens_pedido : compoe
    pedidos ||--o| avaliacoes : recebe

    clientes {
        int cliente_id PK
        text nome
        text cidade
        text estado
        text regiao
        text canal_aquisicao
        date data_cadastro
    }
    produtos {
        int produto_id PK
        text nome_produto
        text categoria
        real preco_unitario
        real custo_unitario
    }
    pedidos {
        int pedido_id PK
        int cliente_id FK
        date data_pedido
        text status
        text metodo_pagamento
        real valor_frete
        date data_entrega_prevista
        date data_entrega_real
    }
    itens_pedido {
        int item_id PK
        int pedido_id FK
        int produto_id FK
        int quantidade
        real preco_venda_unitario
        real desconto_pct
    }
    avaliacoes {
        int avaliacao_id PK
        int pedido_id FK
        int nota
        date data_avaliacao
    }
```

> **Regra de negócio validada:** Antes das análises financeiras (`sql/01_schema_e_validacao.sql`), foi auditada a integridade referencial (0 registros órfãos ou datas inconsistentes) e filtrados apenas pedidos com `status = 'Entregue'` (**87,86%** do total; 6,59% cancelados e 5,55% devolvidos).

---

## 📊 Principais Resultados e Insights

### 1. Crescimento Anual (2024 vs. 2025)

| Ano | Pedidos Entregues | Clientes Ativos | Receita Líquida (R$) | Lucro Bruto (R$) | Margem Bruta | Ticket Médio (R$) | Crescimento YoY |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **2024** | 1.119 | 287 | 396.160,60 | 145.194,61 | 36,65% | 354,03 | — |
| **2025** | 1.413 | 468 | 501.504,59 | 190.204,58 | 37,93% | 354,92 | **+26,59%** |

- A operação cresceu **26,59% em receita** e expandiu a margem bruta em **+1,28 p.p.**, puxada pelo aumento da base ativa (+63,1%), enquanto o ticket médio manteve-se estável (~R$ 354).
- **Cartão de Crédito** (54,33%) e **PIX** (32,17%) representam **86,50%** da receita líquida.

---

### 2. Armadilha de Faturamento vs. Lucro Bruto por Categoria

| Categoria | Receita Líquida (R$) | Share Receita | Lucro Bruto (R$) | Share Lucro | Margem Bruta |
| :--- | ---: | ---: | ---: | ---: | ---: |
| **Eletrônicos** | 298.259,23 | **33,23%** | 62.213,23 | 18,55% | **20,86%** |
| **Casa & Decoração** | 166.992,17 | 18,60% | **80.943,17** | **24,13%** | **48,47%** |
| **Esportes & Lazer** | 121.624,56 | 13,55% | 50.895,56 | 15,17% | 41,85% |
| **Beleza & Cuidados** | 116.154,63 | 12,94% | 60.479,63 | 18,03% | **52,07%** |
| **Moda** | 105.064,76 | 11,70% | 43.509,76 | 12,97% | 41,41% |
| **Escritório** | 89.569,85 | 9,98% | 37.357,85 | 11,14% | 41,71% |

- **Insight-chave:** *Eletrônicos* concentra **1/3 da receita**, mas entrega margem de apenas **20,86%**. Já **Casa & Decoração** gera **30% mais lucro bruto** com pouco mais da metade do faturamento, e **Beleza & Cuidados** entrega quase o mesmo lucro que Eletrônicos com menos de 40% da receita.
- Entre os **Top 10 produtos por lucro bruto**, 5 pertencem a *Casa & Decoração* e 2 a *Beleza & Cuidados*.

---

### 3. Qualidade dos Canais de Aquisição e Segmentação RFM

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

- **Insight-chave:** Embora *Anúncios Pagos* traga o maior volume de novos clientes (167), possui o **menor LTV** (R$ 1.399) e a menor recompra (65,87%), enquanto *Indicação* e *Busca Orgânica* geram até **+45% mais valor por cliente**.
- **Oportunidade imediata de CRM:** Os segmentos *Fiéis em Atenção* (65 clientes) e *Em Risco — Alto Valor* (56 clientes) somam **R$ 215,1 mil em receita histórica** e representam o alvo mais rentável para reativação.

---

### 4. Logística e Impacto Direto na Satisfação

| Status da Entrega | Pedidos Avaliados | Nota Média (1–5) | Promotores (Notas 4–5) | Detratores (Notas 1–2) |
| :--- | ---: | ---: | ---: | ---: |
| **No prazo** | 1.749 | **4,40** | **87,76%** | 5,09% |
| **Atrasado** | 245 | **2,32** | 16,33% | **60,41%** |

- **Concentração regional dos atrasos:** **Norte (29,47%)** e **Nordeste (21,43%)** registram taxas de atraso até **3,6x maiores** que **Sul (8,09%)** e **Sudeste (9,29%)**.
- **Efeito degrau no SLA:** A nota cai de **4,40** (no prazo) para **2,33** já em atrasos curtos de **1 a 3 dias**, provando que quebrar o prazo prometido destrói a experiência mesmo em pequenos atrasos.

---

## 💡 Recomendações de Negócio

1. **Rebalancear mídia e vitrine por margem (não só receita):** Priorizar campanhas de cross-sell de *Casa & Decoração* e *Beleza & Cuidados* para compradores de *Eletrônicos*, elevando a margem consolidada sem depender de desconto agressivo.
2. **Programa estruturado de Indicação + reativação RFM:** Incentivar indicações entre os **151 clientes Campeões** e disparar réguas personalizadas (cupom / frete grátis) para os **121 clientes** de *Fiéis em Atenção* e *Em Risco (Alto Valor)*.
3. **Revisão de SLA e malha logística no Norte e Nordeste:** Recalibrar a estimativa de prazo exibida no checkout para eliminar promessas irreais de 1–3 dias e renegociar transportadoras regionais para reduzir detratores nessas regiões.

---

## 🛠️ Técnicas de SQL Aplicadas

- **Modelagem e Integridade:** `PRIMARY KEY`, `FOREIGN KEY`, `CHECK`, índices e auditoria de qualidade de dados.
- **CTEs encadeadas (`WITH`)** para separar regras de negócio, métricas intermediárias e camada final de apresentação.
- **Window Functions:** `LAG()` (crescimento YoY e MoM), `SUM() OVER (...)` (receita acumulada YTD e Curva ABC/Pareto), `DENSE_RANK()` (ranking de produtos) e `NTILE(4)` (escores RFM).
- **Lógica condicional e datas:** `CASE WHEN`, `strftime()` e `julianday()` para cálculos de recência e SLA logístico.

---

## 📁 Estrutura do Repositório

```text
sql-analise-vendas-ecommerce/
├── data/
│   ├── ecommerce.db                          # Banco SQLite gerado localmente
│   └── raw/                                  # CSVs brutos (clientes, produtos, pedidos, itens, avaliações)
├── scripts/
│   ├── gerar_dados_ecommerce.py              # Script reproduzível (seed=42) para gerar CSVs e banco SQLite
│   └── executar_analise.py                   # Executa e valida todas as consultas SQL no terminal
├── sql/
│   ├── 01_schema_e_validacao.sql             # DDL + auditoria de qualidade de dados
│   ├── 02_kpis_e_evolucao_mensal.sql         # KPIs anuais, YoY, MoM, acumulado YTD e pagamentos
│   ├── 03_performance_produtos_regioes.sql   # Margem por categoria, Curva ABC, Top 10 e regiões
│   ├── 04_retencao_e_segmentacao_rfm.sql     # Recorrência, LTV por canal e segmentação RFM
│   └── 05_eficiencia_logistica.sql           # SLA regional e impacto do atraso nas avaliações
└── README.md
```

---

## ▶️ Como Reproduzir Localmente

Requer apenas **Python 3.10+** (utiliza apenas biblioteca padrão `sqlite3`, sem dependências externas):

```bash
# 1. Gerar os CSVs e recriar o banco SQLite
python scripts/gerar_dados_ecommerce.py

# 2. Executar todas as consultas analíticas SQL e visualizar as tabelas no terminal
python scripts/executar_analise.py
```

---

**Autor:** Fernando Alves Guimarães Monteiro — [LinkedIn](https://www.linkedin.com/in/fernando-alves-guimar%C3%A3es-monteiro-838608233) · [E-mail](mailto:alves.fernando.gm@gmail.com) · [GitHub](https://github.com/freaxalves-hub)
