# Guia Prático: BigQuery Sandbox + Google Sheets

Este guia explica como reproduzir 100% da análise deste repositório usando apenas **Google BigQuery** (via BigQuery Sandbox gratuito) e **Google Sheets**.

---

## Etapa 1 — Carregar os dados no BigQuery Sandbox

1. Acesse o [Google Cloud Console — BigQuery](https://console.cloud.google.com/bigquery) e ative o **BigQuery Sandbox** (gratuito, não exige cartão de crédito).
2. No painel **Explorer**, clique nos três pontos do seu projeto e selecione **Criar conjunto de dados (Create dataset)**:
   - **ID do conjunto de dados:** `ecommerce_analytics`
   - **Localização:** `US (várias regiões nos Estados Unidos)`
3. Execute a **Parte A** de [`sql/01_schema_bigquery_e_validacao.sql`](../sql/01_schema_bigquery_e_validacao.sql) para criar as 5 tabelas com particionamento e clusterização.
4. Para cada arquivo em `data/raw/` (`clientes.csv`, `produtos.csv`, `pedidos.csv`, `itens_pedido.csv`, `avaliacoes.csv`), clique na tabela correspondente → **Carregar (Upload)** → formato **CSV** → marque **Pular linhas de cabeçalho = 1** (ou crie a tabela direto no upload com *Detecção automática de esquema*).
5. Execute a **Parte B** de `01_schema_bigquery_e_validacao.sql` para validar volumetria, período e integridade.

---

## Etapa 2 — Executar as análises e criar as Views

Execute no **BigQuery Studio**, na ordem:

1. `sql/02_kpis_e_evolucao_mensal.sql` — KPIs anuais (YoY), evolução mensal (MoM + YTD) e pagamentos.
2. `sql/03_performance_produtos_regioes.sql` — Receita vs. margem por categoria, Curva ABC, Top 10 (`QUALIFY`) e regiões.
3. `sql/04_retencao_e_segmentacao_rfm.sql` — Recorrência, LTV por canal e segmentação RFM (`NTILE(4)`).
4. `sql/05_eficiencia_logistica.sql` — SLA regional e impacto do atraso nas notas de avaliação.
5. `sql/06_views_google_sheets.sql` — Cria 4 *Views* otimizadas para consumo no Google Sheets:
   - `vw_sheets_evolucao_mensal`
   - `vw_sheets_categorias_margem`
   - `vw_sheets_rfm_segmentos`
   - `vw_sheets_logistica_regiao`

---

## Etapa 3 — Conectar e visualizar no Google Sheets

Você tem duas formas de abrir e trabalhar com o painel no Google Sheets:

### Opção A — Importar a planilha pronta deste repositório (mais rápido)
1. Baixe [`sheets/painel_ecommerce_google_sheets.xlsx`](painel_ecommerce_google_sheets.xlsx).
2. No [Google Sheets](https://sheets.google.com), clique em **Arquivo → Importar → Fazer upload** e selecione o arquivo.
3. Todas as 5 abas (`Resumo_Executivo`, `Evolucao_Mensal`, `Categorias_e_Margem`, `Canais_e_RFM` e `Logistica_SLA`), fórmulas e gráficos serão convertidos automaticamente para o formato nativo do Google Sheets.

### Opção B — Conectar diretamente ao BigQuery (Connected Sheets / Exportação)
- **Contas Google Workspace (Connected Sheets):** no Google Sheets, vá em **Dados → Conectores de dados → Conectar ao BigQuery** e selecione cada `vw_sheets_*` criada em `ecommerce_analytics`.
- **Contas gratuitas (Sandbox):** após rodar cada `SELECT * FROM ecommerce_analytics.vw_sheets_*` no BigQuery Studio, clique em **Salvar resultados → Planilhas Google** (ou **Explorar dados → Explorar com o Planilhas**).

---

## Fórmulas de Google Sheets aplicadas no painel

| Aba | Fórmula (PT-BR) | Finalidade |
| :--- | :--- | :--- |
| `Resumo_Executivo` | `=SOMASE(Evolucao_Mensal!A2:A25; 2025; Evolucao_Mensal!F2:F25)` | Consolidar receita e lucro de 2024 vs. 2025 dinamicamente |
| `Resumo_Executivo` | `=SEERRO((C7-B7)/B7; 0)` | Calcular crescimento anual (YoY %) sem risco de divisão por zero |
| `Evolucao_Mensal` | `=SEERRO((F3-F2)/F2; 0)` | Variação mensal de receita (MoM %) |
| `Evolucao_Mensal` | `=SOMASES($F$2:F2; $A$2:A2; A2)` | Receita acumulada no ano (YTD) reiniciando em janeiro |
| `Categorias_e_Margem` | `=SEERRO(E2/D2; 0)` e `=D2/$D$8` | Margem bruta e participação na receita/lucro |
| `Canais_e_RFM` | `=SE(A2="Campeões"; "Programa VIP e Indicação"; ...)` | Traduzir cada segmento RFM em ação prática de CRM |
| `Logistica_SLA` | `=SEERRO(E2/B2; 0)` e `=D2-C2` | Taxa de atraso (%) e desvio entre prazo real e previsto |
