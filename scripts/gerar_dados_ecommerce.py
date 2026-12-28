"""
Gerador reproduzível da base relacional de E-commerce (2024-2025).
Cria os arquivos CSV em data/raw/ e popula o banco SQLite em data/ecommerce.db.

Uso:
    python scripts/gerar_dados_ecommerce.py
"""

from __future__ import annotations

import csv
import random
import sqlite3
from datetime import date, timedelta
from pathlib import Path

SEED = 42
BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data"
RAW_DIR = DATA_DIR / "raw"
DB_PATH = DATA_DIR / "ecommerce.db"

PRIMEIROS_NOMES = [
    "Ana", "Bruno", "Camila", "Daniel", "Eduarda", "Felipe", "Gabriela",
    "Henrique", "Isabela", "João", "Karina", "Lucas", "Mariana", "Nathan",
    "Olívia", "Pedro", "Rafaela", "Samuel", "Tatiana", "Vinícius",
    "Amanda", "Caio", "Fernanda", "Gustavo", "Juliana", "Leonardo",
    "Larissa", "Matheus", "Patrícia", "Rodrigo", "Thiago", "Vanessa",
]

SOBRENOMES = [
    "Silva", "Santos", "Oliveira", "Souza", "Rodrigues", "Ferreira",
    "Alves", "Pereira", "Lima", "Gomes", "Costa", "Ribeiro", "Martins",
    "Carvalho", "Almeida", "Lopes", "Soares", "Fernandes", "Vieira",
    "Barbosa", "Rocha", "Dias", "Nascimento", "Monteiro", "Mendes",
]

CIDADES_ESTADOS = [
    # (cidade, estado, regiao, peso, frete_base, prazo_base, prob_atraso)
    ("São Paulo", "SP", "Sudeste", 24, 18.0, 4, 0.06),
    ("Campinas", "SP", "Sudeste", 6, 20.0, 5, 0.07),
    ("Rio de Janeiro", "RJ", "Sudeste", 12, 22.0, 5, 0.09),
    ("Belo Horizonte", "MG", "Sudeste", 8, 24.0, 6, 0.08),
    ("Curitiba", "PR", "Sul", 8, 23.0, 5, 0.07),
    ("Porto Alegre", "RS", "Sul", 7, 26.0, 6, 0.08),
    ("Florianópolis", "SC", "Sul", 4, 25.0, 6, 0.08),
    ("Salvador", "BA", "Nordeste", 6, 36.0, 9, 0.22),
    ("Recife", "PE", "Nordeste", 5, 38.0, 10, 0.24),
    ("Fortaleza", "CE", "Nordeste", 5, 39.0, 10, 0.25),
    ("Brasília", "DF", "Centro-Oeste", 6, 28.0, 6, 0.11),
    ("Goiânia", "GO", "Centro-Oeste", 4, 29.0, 7, 0.12),
    ("Manaus", "AM", "Norte", 3, 52.0, 14, 0.30),
    ("Belém", "PA", "Norte", 2, 48.0, 13, 0.27),
]

CANAIS_AQUISICAO = [
    # (canal, peso, fator_retencao)
    ("Busca Orgânica", 28, 1.35),
    ("Anúncios Pagos", 30, 0.80),
    ("Redes Sociais", 20, 0.95),
    ("Indicação", 12, 1.55),
    ("E-mail Marketing", 10, 1.15),
]

METODOS_PAGAMENTO = [
    ("Cartão de Crédito", 54),
    ("PIX", 33),
    ("Boleto", 9),
    ("Cartão de Débito", 4),
]

CATALOGO_PRODUTOS = [
    # (nome_produto, categoria, preco_unitario, custo_unitario, peso_venda)
    ("Fone Bluetooth Noise Cancelling", "Eletrônicos", 349.90, 262.00, 14),
    ("Teclado Mecânico Sem Fio", "Eletrônicos", 429.90, 326.00, 10),
    ("Mouse Ergonômico Pro", "Eletrônicos", 189.90, 142.00, 16),
    ("Monitor 24'' Full HD IPS", "Eletrônicos", 899.90, 710.00, 6),
    ("Carregador Portátil 20000mAh", "Eletrônicos", 159.90, 118.00, 15),
    ("Webcam Full HD 1080p", "Eletrônicos", 249.90, 190.00, 9),
    ("Smartwatch Fitness GPS", "Eletrônicos", 549.90, 428.00, 8),
    ("Cafeteira Elétrica Programável", "Casa & Decoração", 279.90, 148.00, 11),
    ("Jogo de Lençol Algodão 400 Fios", "Casa & Decoração", 229.90, 112.00, 13),
    ("Luminária de Mesa LED Minimalista", "Casa & Decoração", 139.90, 68.00, 14),
    ("Kit Potes Herméticos 10 Peças", "Casa & Decoração", 149.90, 71.00, 16),
    ("Difusor Aromático Ultrassônico", "Casa & Decoração", 119.90, 56.00, 12),
    ("Tapete Sala Geométrico 2x1,5m", "Casa & Decoração", 319.90, 168.00, 7),
    ("Sérum Facial Vitamina C 30ml", "Beleza & Cuidados", 114.90, 51.00, 18),
    ("Protetor Solar Facial FPS 60", "Beleza & Cuidados", 89.90, 42.00, 20),
    ("Kit Hidratação Capilar Profissional", "Beleza & Cuidados", 169.90, 79.00, 12),
    ("Escova Secadora Modeladora", "Beleza & Cuidados", 199.90, 98.00, 10),
    ("Hidratante Corporal Ácido Hialurônico", "Beleza & Cuidados", 79.90, 35.00, 15),
    ("Tênis Corrida Amortecimento", "Esportes & Lazer", 389.90, 238.00, 10),
    ("Garrafa Térmica Inox 750ml", "Esportes & Lazer", 99.90, 52.00, 18),
    ("Tapete Yoga Antiderrapante", "Esportes & Lazer", 129.90, 69.00, 13),
    ("Kit Elásticos de Treino 5 Níveis", "Esportes & Lazer", 74.90, 38.00, 15),
    ("Mochila Esportiva Impermeável", "Esportes & Lazer", 219.90, 125.00, 9),
    ("Jaqueta Corta-Vento Unissex", "Moda", 249.90, 145.00, 9),
    ("Camiseta Básica Algodão Pima", "Moda", 89.90, 46.00, 17),
    ("Calça Jeans Slim Stretch", "Moda", 199.90, 114.00, 11),
    ("Mochila Executiva Notebook 15''", "Moda", 269.90, 154.00, 10),
    ("Cadeira Escritório Ergonômica", "Escritório", 749.90, 472.00, 5),
    ("Suporte Articulado para Monitor", "Escritório", 189.90, 106.00, 11),
    ("Caderno Inteligente Reposicionável", "Escritório", 94.90, 45.00, 14),
    ("Apoio Ergonômico para Pés", "Escritório", 109.90, 58.00, 10),
]

SAZONALIDADE_MENSAL = {
    1: 0.90,
    2: 0.82,
    3: 0.95,
    4: 0.98,
    5: 1.18,  # Dia das Mães
    6: 1.02,
    7: 0.96,
    8: 1.04,  # Dia dos Pais
    9: 1.00,
    10: 1.06,
    11: 1.48,  # Black Friday
    12: 1.28,  # Natal
}


def escrever_csv(caminho: Path, colunas: list[str], linhas: list[tuple]) -> None:
    with caminho.open("w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(colunas)
        writer.writerows(linhas)


def gerar_base() -> None:
    rng = random.Random(SEED)
    RAW_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Produtos
    produtos = []
    pesos_produtos = []
    for idx, (nome, cat, preco, custo, peso) in enumerate(CATALOGO_PRODUTOS, start=1):
        produtos.append((idx, nome, cat, preco, custo))
        pesos_produtos.append(peso)

    # 2. Clientes (680 clientes cadastrados entre 2023-10-01 e 2025-11-30)
    clientes = []
    meta_clientes = {}
    pesos_cidades = [c[3] for c in CIDADES_ESTADOS]
    pesos_canais = [c[1] for c in CANAIS_AQUISICAO]
    inicio_cad = date(2023, 10, 1)
    fim_cad = date(2025, 11, 20)
    dias_cad = (fim_cad - inicio_cad).days

    for cid in range(1, 681):
        nome = f"{rng.choice(PRIMEIROS_NOMES)} {rng.choice(SOBRENOMES)}"
        cidade_info = rng.choices(CIDADES_ESTADOS, weights=pesos_cidades, k=1)[0]
        canal_info = rng.choices(CANAIS_AQUISICAO, weights=pesos_canais, k=1)[0]
        data_cad = inicio_cad + timedelta(days=rng.randint(0, dias_cad))
        clientes.append((
            cid,
            nome,
            cidade_info[0],
            cidade_info[1],
            cidade_info[2],
            canal_info[0],
            data_cad.isoformat(),
        ))
        meta_clientes[cid] = {
            "data_cadastro": data_cad,
            "frete_base": cidade_info[4],
            "prazo_base": cidade_info[5],
            "prob_atraso": cidade_info[6],
            "fator_retencao": canal_info[2],
            # Propensão individual de compra (cria base natural de VIPs vs. ocasionais)
            "propensao": rng.choices([0.4, 1.0, 2.4, 4.2], weights=[40, 35, 17, 8], k=1)[0],
        }

    # 3. Pedidos, Itens e Avaliações ao longo de 24 meses (2024-01 a 2025-12)
    pedidos = []
    itens_pedido = []
    avaliacoes = []

    pedido_id = 1
    item_id = 1
    avaliacao_id = 1
    pesos_pag = [m[1] for m in METODOS_PAGAMENTO]
    nomes_pag = [m[0] for m in METODOS_PAGAMENTO]

    for ano in (2024, 2025):
        crescimento_ano = 1.0 if ano == 2024 else 1.24
        for mes in range(1, 13):
            base_mensal = 102 * crescimento_ano * SAZONALIDADE_MENSAL[mes]
            qtd_pedidos_mes = int(round(base_mensal + rng.uniform(-6, 6)))

            primeiro_dia = date(ano, mes, 1)
            if mes == 12:
                ultimo_dia = date(ano, 12, 31)
            else:
                ultimo_dia = date(ano, mes + 1, 1) - timedelta(days=1)
            dias_no_mes = (ultimo_dia - primeiro_dia).days

            elegiveis = [
                cid for cid, info in meta_clientes.items()
                if info["data_cadastro"] <= ultimo_dia
            ]
            pesos_elegiveis = [
                meta_clientes[cid]["propensao"] * meta_clientes[cid]["fator_retencao"]
                for cid in elegiveis
            ]

            for _ in range(qtd_pedidos_mes):
                cid = rng.choices(elegiveis, weights=pesos_elegiveis, k=1)[0]
                info = meta_clientes[cid]

                min_dia = max(primeiro_dia, info["data_cadastro"])
                intervalo = max(0, (ultimo_dia - min_dia).days)
                data_ped = min_dia + timedelta(days=rng.randint(0, intervalo))

                # Status: ~88% Entregue, ~7% Cancelado, ~5% Devolvido
                status = rng.choices(
                    ["Entregue", "Cancelado", "Devolvido"],
                    weights=[88, 7, 5],
                    k=1,
                )[0]
                metodo_pag = rng.choices(nomes_pag, weights=pesos_pag, k=1)[0]
                frete = round(info["frete_base"] * rng.uniform(0.85, 1.25), 2)

                prazo_previsto = info["prazo_base"] + rng.randint(0, 3)
                data_prev = data_ped + timedelta(days=prazo_previsto)

                if status == "Cancelado":
                    data_prev_str = None
                    data_real_str = None
                    atrasado = False
                else:
                    # Black Friday aumenta ligeiramente atrasos
                    prob_atraso = info["prob_atraso"] + (0.06 if mes == 11 else 0.0)
                    atrasado = rng.random() < prob_atraso
                    if atrasado:
                        dias_atraso = rng.randint(2, 9)
                        data_real = data_prev + timedelta(days=dias_atraso)
                    else:
                        dias_adiantado = rng.randint(0, min(3, prazo_previsto - 1))
                        data_real = data_prev - timedelta(days=dias_adiantado)
                    data_prev_str = data_prev.isoformat()
                    data_real_str = data_real.isoformat()

                pedidos.append((
                    pedido_id,
                    cid,
                    data_ped.isoformat(),
                    status,
                    metodo_pag,
                    frete,
                    data_prev_str,
                    data_real_str,
                ))

                # 1 a 3 itens distintos por pedido
                n_itens = rng.choices([1, 2, 3], weights=[62, 28, 10], k=1)[0]
                escolhidos = []
                while len(escolhidos) < n_itens:
                    prod = rng.choices(produtos, weights=pesos_produtos, k=1)[0]
                    if prod[0] not in {p[0] for p in escolhidos}:
                        escolhidos.append(prod)

                for prod in escolhidos:
                    qtd = rng.choices([1, 2, 3], weights=[78, 17, 5], k=1)[0]
                    # Black Friday e PIX tendem a ter descontos promocionais
                    if mes == 11:
                        desconto = rng.choices([0.05, 0.10, 0.15, 0.20], weights=[20, 35, 30, 15], k=1)[0]
                    elif metodo_pag == "PIX":
                        desconto = rng.choices([0.0, 0.05, 0.10], weights=[35, 50, 15], k=1)[0]
                    else:
                        desconto = rng.choices([0.0, 0.05, 0.10], weights=[72, 20, 8], k=1)[0]

                    itens_pedido.append((
                        item_id,
                        pedido_id,
                        prod[0],
                        qtd,
                        prod[3],
                        desconto,
                    ))
                    item_id += 1

                # Avaliações: ~78% dos pedidos entregues e ~65% dos devolvidos são avaliados
                if status == "Entregue" and rng.random() < 0.78:
                    if atrasado:
                        nota = rng.choices([1, 2, 3, 4, 5], weights=[32, 30, 22, 11, 5], k=1)[0]
                    else:
                        nota = rng.choices([1, 2, 3, 4, 5], weights=[2, 3, 8, 27, 60], k=1)[0]
                    data_aval = date.fromisoformat(data_real_str) + timedelta(days=rng.randint(1, 7))
                    avaliacoes.append((avaliacao_id, pedido_id, nota, data_aval.isoformat()))
                    avaliacao_id += 1
                elif status == "Devolvido" and rng.random() < 0.65:
                    nota = rng.choices([1, 2, 3], weights=[55, 30, 15], k=1)[0]
                    data_aval = date.fromisoformat(data_real_str) + timedelta(days=rng.randint(2, 10))
                    avaliacoes.append((avaliacao_id, pedido_id, nota, data_aval.isoformat()))
                    avaliacao_id += 1

                pedido_id += 1

    # Exportar CSVs brutos
    escrever_csv(
        RAW_DIR / "clientes.csv",
        ["cliente_id", "nome", "cidade", "estado", "regiao", "canal_aquisicao", "data_cadastro"],
        clientes,
    )
    escrever_csv(
        RAW_DIR / "produtos.csv",
        ["produto_id", "nome_produto", "categoria", "preco_unitario", "custo_unitario"],
        produtos,
    )
    escrever_csv(
        RAW_DIR / "pedidos.csv",
        [
            "pedido_id", "cliente_id", "data_pedido", "status",
            "metodo_pagamento", "valor_frete", "data_entrega_prevista", "data_entrega_real",
        ],
        pedidos,
    )
    escrever_csv(
        RAW_DIR / "itens_pedido.csv",
        ["item_id", "pedido_id", "produto_id", "quantidade", "preco_venda_unitario", "desconto_pct"],
        itens_pedido,
    )
    escrever_csv(
        RAW_DIR / "avaliacoes.csv",
        ["avaliacao_id", "pedido_id", "nota", "data_avaliacao"],
        avaliacoes,
    )

    # Criar e popular banco SQLite
    if DB_PATH.exists():
        DB_PATH.unlink()

    conn = sqlite3.connect(DB_PATH)
    conn.execute("PRAGMA foreign_keys = ON;")

    schema_sql = (BASE_DIR / "sql" / "01_schema_e_validacao.sql").read_text(encoding="utf-8")
    ddl_parte = schema_sql.split("-- PARTE B:")[0]
    conn.executescript(ddl_parte)

    conn.executemany("INSERT INTO clientes VALUES (?, ?, ?, ?, ?, ?, ?)", clientes)
    conn.executemany("INSERT INTO produtos VALUES (?, ?, ?, ?, ?)", produtos)
    conn.executemany("INSERT INTO pedidos VALUES (?, ?, ?, ?, ?, ?, ?, ?)", pedidos)
    conn.executemany("INSERT INTO itens_pedido VALUES (?, ?, ?, ?, ?, ?)", itens_pedido)
    conn.executemany("INSERT INTO avaliacoes VALUES (?, ?, ?, ?)", avaliacoes)
    conn.commit()
    conn.close()

    print(
        f"Base gerada com sucesso em {DB_PATH}\n"
        f"- clientes: {len(clientes)}\n"
        f"- produtos: {len(produtos)}\n"
        f"- pedidos: {len(pedidos)}\n"
        f"- itens_pedido: {len(itens_pedido)}\n"
        f"- avaliacoes: {len(avaliacoes)}"
    )


if __name__ == "__main__":
    gerar_base()
