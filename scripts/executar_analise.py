"""
Executor de validação para todas as consultas analíticas SQL do projeto.
Lê os arquivos em sql/, executa cada SELECT contra data/ecommerce.db
e imprime tabelas formatadas no terminal.

Uso:
    python scripts/executar_analise.py
"""

from __future__ import annotations

import sqlite3
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
DB_PATH = BASE_DIR / "data" / "ecommerce.db"
SQL_DIR = BASE_DIR / "sql"


def formatar_tabela(colunas: list[str], linhas: list[tuple]) -> str:
    str_linhas = [["" if v is None else str(v) for v in linha] for linha in linhas]
    larguras = [
        max(len(col), *(len(r[i]) for r in str_linhas)) if str_linhas else len(col)
        for i, col in enumerate(colunas)
    ]
    sep = "+-" + "-+-".join("-" * w for w in larguras) + "-+"
    cab = "| " + " | ".join(col.ljust(larguras[i]) for i, col in enumerate(colunas)) + " |"
    corpo = [
        "| " + " | ".join(r[i].ljust(larguras[i]) for i in range(len(colunas))) + " |"
        for r in str_linhas
    ]
    return "\n".join([sep, cab, sep, *corpo, sep])


def extrair_consultas(sql_text: str) -> list[tuple[str, str]]:
    """Separa statements SQL mantendo o comentário imediato como título."""
    blocos = []
    atual_comentarios: list[str] = []
    atual_sql: list[str] = []

    for linha in sql_text.splitlines():
        strip = linha.strip()
        if not atual_sql:
            if strip.startswith("--"):
                texto = strip.lstrip("- ").strip()
                if texto and not set(texto) <= {"=", "-"}:
                    atual_comentarios.append(texto)
            elif strip:
                atual_sql.append(linha)
        else:
            atual_sql.append(linha)
            if strip.endswith(";"):
                stmt = "\n".join(atual_sql).strip()
                titulo = atual_comentarios[-1] if atual_comentarios else "Consulta"
                blocos.append((titulo, stmt))
                atual_comentarios = []
                atual_sql = []
    return blocos


def main() -> None:
    if not DB_PATH.exists():
        raise FileNotFoundError(
            f"Banco {DB_PATH} não encontrado. Execute scripts/gerar_dados_ecommerce.py primeiro."
        )

    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()

    for arquivo in sorted(SQL_DIR.glob("*.sql")):
        print(f"\n{'=' * 78}")
        print(f"ARQUIVO: {arquivo.name}")
        print(f"{'=' * 78}")
        consultas = extrair_consultas(arquivo.read_text(encoding="utf-8"))
        for titulo, stmt in consultas:
            primeira = stmt.lstrip().upper()
            if not (primeira.startswith("SELECT") or primeira.startswith("WITH")):
                continue
            cur.execute(stmt)
            colunas = [d[0] for d in cur.description]
            linhas = cur.fetchall()
            print(f"\n>> {titulo}")
            print(formatar_tabela(colunas, linhas))

    conn.close()


if __name__ == "__main__":
    main()
