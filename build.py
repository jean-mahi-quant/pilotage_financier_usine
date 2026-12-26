"""Construit la base SQL et exporte les tables du modèle en étoile pour Power BI.

Usage :  python build.py            (Windows : py build.py)
Aucune dépendance : bibliothèque standard Python uniquement.
"""
import csv
import sqlite3
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
RAW = ROOT / "data" / "raw"
OUT = ROOT / "data" / "powerbi"
DB = ROOT / "build" / "pilotage.db"
SQL = ROOT / "sql"

TABLES_EXPORT = ["dim_date", "dim_entite", "dim_compte", "fact_couts", "fact_production"]


def run_sql(con, nom):
    con.executescript((SQL / nom).read_text(encoding="utf-8"))


def charger_csv(con, fichier, table, nb_cols):
    with open(RAW / fichier, newline="", encoding="utf-8") as f:
        lecteur = csv.reader(f)
        next(lecteur)
        con.executemany(f"INSERT INTO {table} VALUES ({','.join('?' * nb_cols)})", lecteur)


def exporter(con, table):
    cur = con.execute(f"SELECT * FROM {table}")
    cols = [c[0] for c in cur.description]
    with open(OUT / f"{table}.csv", "w", newline="", encoding="utf-8-sig") as f:
        w = csv.writer(f)
        w.writerow(cols)
        w.writerows(cur.fetchall())


def main():
    if not (RAW / "couts_raw.csv").exists():
        subprocess.run([sys.executable, str(ROOT / "scripts" / "generate_data.py")], check=True)

    DB.parent.mkdir(exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    if DB.exists():
        DB.unlink()
    con = sqlite3.connect(DB)

    run_sql(con, "01_schema_et_referentiels.sql")
    charger_csv(con, "couts_raw.csv", "couts_raw", 5)
    charger_csv(con, "production_raw.csv", "production_raw", 3)
    for script in ["02_nettoyage.sql", "03_modele_etoile.sql", "04_vues_kpi.sql", "05_controles_qualite.sql"]:
        run_sql(con, script)
    con.commit()

    print("=== Contrôles qualité ===")
    for nom, val in con.execute("SELECT controle, valeur FROM controle_qualite"):
        print(f"{nom:<52} {val:>6}")

    for t in TABLES_EXPORT:
        exporter(con, t)
    print(f"\nExport Power BI : {', '.join(t + '.csv' for t in TABLES_EXPORT)} -> data/powerbi/")

    print("\n=== Synthèse annuelle par entité (€) ===")
    for r in con.execute("SELECT * FROM v_synthese_annuelle ORDER BY annee, ecart DESC"):
        print(r)
    print("\n=== Top 10 des dépassements 2025 ===")
    for r in con.execute("SELECT * FROM v_top_depassements_2025"):
        print(r)
    con.close()


if __name__ == "__main__":
    main()
