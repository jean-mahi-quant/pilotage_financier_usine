"""Génère des données SIMULÉES de contrôle de gestion d'une usine fictive (2024-2025).

Les fichiers produits imitent des extractions "sales" de systèmes sources :
formats de dates mixtes, noms d'entités incohérents, décimales à virgule,
séparateurs de milliers, doublons, valeurs manquantes, entité inconnue.
Aucune donnée réelle d'entreprise n'est utilisée.

Bibliothèque standard uniquement (pas d'installation nécessaire).
"""
import csv
import random
from pathlib import Path

random.seed(2026)

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "data" / "raw"

# Poids de chaque centre de coût et répartition de son budget par compte
ENTITES = {"Usinage": 1.00, "Assemblage": 0.90, "Logistique": 0.40,
           "Qualité": 0.25, "Maintenance": 0.35, "Support": 0.30}
PART = {  # MAT, MO, ENE, MNT, SST, FGX
    "Usinage":     {"MAT": .30, "MO": .30, "ENE": .15, "MNT": .10, "SST": .05, "FGX": .10},
    "Assemblage":  {"MAT": .40, "MO": .35, "ENE": .05, "MNT": .05, "SST": .05, "FGX": .10},
    "Logistique":  {"MAT": .05, "MO": .45, "ENE": .10, "MNT": .10, "SST": .25, "FGX": .05},
    "Qualité":     {"MAT": .05, "MO": .60, "ENE": .05, "MNT": .05, "SST": .15, "FGX": .10},
    "Maintenance": {"MAT": .15, "MO": .40, "ENE": .05, "MNT": .10, "SST": .25, "FGX": .05},
    "Support":     {"MO": .50, "ENE": .05, "MNT": .05, "SST": .10, "FGX": .30},
}
BASE_MENSUELLE = 1_000_000  # coût mensuel budgété de l'entité la plus lourde (€)
MOIS = [(y, m) for y in (2024, 2025) for m in range(1, 13)]
SAISON = {8: 0.70, 12: 0.85, 1: 0.95}


def saison(m):
    return SAISON.get(m, 1.0)


def fmt_date(y, m):
    return f"{y}-{m:02d}-01" if random.random() < 0.7 else f"01/{m:02d}/{y}"


def fmt_montant(v):
    r = random.random()
    if r < 0.55:
        return f"{v:.2f}"
    if r < 0.85:
        return f"{v:.2f}".replace(".", ",")
    return f"{v:,.2f}".replace(",", " ").replace(".", ",")


def fmt_entite(nom):
    return random.choice([nom, nom, nom.upper(), nom.lower(), " " + nom, nom + " "])


def fmt_compte(code):
    return random.choice([code, code, code.lower(), code + " "])


def main():
    RAW.mkdir(parents=True, exist_ok=True)

    # --- Production (niveau usine) ---
    prod = {}
    for y, m in MOIS:
        budget = round(20000 * saison(m) * (1.03 if y == 2025 else 1))
        reel = round(budget * (1 + random.gauss(0, 0.04)))
        prod[(y, m)] = (budget, reel)

    # --- Coûts ---
    lignes = []
    for y, m in MOIS:
        ub, ur = prod[(y, m)]
        for ent, poids in ENTITES.items():
            for compte, part in PART[ent].items():
                budget = poids * BASE_MENSUELLE * part * (0.5 + 0.5 * saison(m)) * (1.03 if y == 2025 else 1)
                f = 1 + random.gauss(0, 0.02)
                if compte == "MAT":
                    f *= ur / ub                       # les matières suivent le volume
                if ent == "Usinage" and compte == "ENE" and m in (11, 12, 1, 2, 3):
                    f *= 1.18 if y == 2025 else 1.06   # surconsommation d'énergie en hiver
                if ent == "Assemblage" and compte == "MNT" and y == 2025 and 5 <= m <= 9:
                    f *= 1.25                           # dérive maintenance été 2025
                if ent == "Logistique" and compte == "SST" and y == 2025:
                    f *= 1 + 0.01 * m                   # sous-traitance en hausse progressive
                lignes.append({"y": y, "m": m, "ent": ent, "compte": compte,
                               "budget": budget, "reel": budget * f})

    sortie = []
    for l in lignes:
        reel_txt = "" if random.random() < 0.01 else fmt_montant(l["reel"])  # ~1 % de réel manquant
        sortie.append([fmt_date(l["y"], l["m"]), fmt_entite(l["ent"]), fmt_compte(l["compte"]),
                       fmt_montant(l["budget"]), reel_txt])
    # doublons (~3 %) avec un formatage différent
    for l in random.sample(lignes, k=int(len(lignes) * 0.03)):
        sortie.append([fmt_date(l["y"], l["m"]), fmt_entite(l["ent"]), fmt_compte(l["compte"]),
                       fmt_montant(l["budget"]), fmt_montant(l["reel"])])
    # entité inconnue
    for _ in range(3):
        y, m = random.choice(MOIS)
        sortie.append([fmt_date(y, m), "Atelier Test", "MAT", fmt_montant(12345.6), fmt_montant(13000.1)])
    random.shuffle(sortie)

    with open(RAW / "couts_raw.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["periode", "entite", "compte", "montant_budget", "montant_reel"])
        w.writerows(sortie)

    # --- Production brute ---
    def fmt_unites(v):
        return f"{v:,}".replace(",", " ") if random.random() < 0.4 else str(v)

    p_sortie = [[fmt_date(y, m), fmt_unites(b), fmt_unites(r)] for (y, m), (b, r) in prod.items()]
    (y, m) = random.choice(MOIS)
    b, r = prod[(y, m)]
    p_sortie.append([fmt_date(y, m), fmt_unites(b), fmt_unites(r)])  # un doublon
    random.shuffle(p_sortie)
    with open(RAW / "production_raw.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["periode", "unites_budget", "unites_reelles"])
        w.writerows(p_sortie)

    print(f"couts_raw.csv : {len(sortie)} lignes | production_raw.csv : {len(p_sortie)} lignes")


if __name__ == "__main__":
    main()
