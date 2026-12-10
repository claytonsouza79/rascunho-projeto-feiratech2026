"""
migrate_sqlite_to_supabase.py — Copia os dados do banco SQLite local
(data/feira_tech.db, ou o caminho em DATA_PATH) para o Postgres do Supabase.

Use isto UMA VEZ, se você já tem dados num arquivo .db local que quer
preservar. Se está começando do zero (banco vazio), não precisa rodar isto:
basta subir o app com DATABASE_URL configurado que as tabelas são criadas
automaticamente.

Uso:
    export DATABASE_URL="postgresql://...supabase..."   # ou DATA_PATH, se o
                                                          # .db não estiver em
                                                          # ./data/feira_tech.db
    python migrate_sqlite_to_supabase.py

O script é seguro para rodar mais de uma vez: usa "ON CONFLICT DO NOTHING",
então registros já migrados não são duplicados.
"""
from __future__ import annotations

import os
import sqlite3
import sys

DATABASE_URL = os.environ.get("DATABASE_URL", "").strip()
if not DATABASE_URL:
    sys.exit("Defina DATABASE_URL (a connection string do Supabase) antes de rodar este script.")

import psycopg2  # noqa: E402

import db_store as store  # noqa: E402  (reaproveita a lógica de resolver o caminho do .db)

SQLITE_PATH = os.environ.get("SQLITE_SOURCE_PATH") or os.path.join(
    store.BASE_DIR, "data", "feira_tech.db"
)

TABLES = ["stands", "visitors", "visits", "engagements", "recoveries"]


def main() -> None:
    if not os.path.exists(SQLITE_PATH):
        sys.exit(f"Não encontrei o banco SQLite em {SQLITE_PATH}. "
                  f"Aponte SQLITE_SOURCE_PATH para o arquivo .db certo.")

    print(f"Origem:  {SQLITE_PATH}")
    print(f"Destino: Postgres (Supabase)\n")

    src = sqlite3.connect(SQLITE_PATH)
    src.row_factory = sqlite3.Row

    dsn = DATABASE_URL
    if "sslmode=" not in dsn:
        dsn += ("&" if "?" in dsn else "?") + "sslmode=require"
    dst = psycopg2.connect(dsn)
    cur = dst.cursor()

    # Garante que as tabelas existem no destino antes de inserir.
    cur.execute(store.SCHEMA_PG)
    dst.commit()

    total_geral = 0
    for table in TABLES:
        rows = src.execute(f"SELECT * FROM {table}").fetchall()
        if not rows:
            print(f"  {table}: 0 registros (nada a copiar)")
            continue

        cols = rows[0].keys()
        placeholders = ", ".join(["%s"] * len(cols))
        col_list = ", ".join(cols)
        sql = (
            f"INSERT INTO {table} ({col_list}) VALUES ({placeholders}) "
            f"ON CONFLICT (id) DO NOTHING"
        )
        for row in rows:
            cur.execute(sql, tuple(row[c] for c in cols))
        dst.commit()
        print(f"  {table}: {len(rows)} registros copiados")
        total_geral += len(rows)

    cur.close()
    dst.close()
    src.close()
    print(f"\nConcluído: {total_geral} registros migrados para o Supabase.")


if __name__ == "__main__":
    main()
