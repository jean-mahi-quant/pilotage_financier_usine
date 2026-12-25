# Pilotage financier d'une usine : SQL et Power BI

Projet de contrôle de gestion industriel : à partir d'extractions comptables « sales », nettoyer les données en SQL, construire un modèle en étoile et piloter l'écart budget / réel dans un tableau de bord Power BI.

> **Données simulées.** L'usine, ses ateliers et tous les montants sont fictifs, générés par `scripts/generate_data.py`. Les constats ci-dessous décrivent ces données simulées, pas une entreprise réelle.

## Objectif

Répondre à des questions de contrôle de gestion :
- Où sont les écarts entre budget et réel, par atelier et par nature de coût ?
- Le coût unitaire de production dérive-t-il ?
- Les données source sont-elles fiables ? Qu'a-t-on dû corriger ou écarter ?

## Données

| Fichier brut | Contenu | Problèmes volontairement introduits |
|---|---|---|
| `data/raw/couts_raw.csv` | Budget et réel par mois, atelier et nature de coût (24 mois, 6 ateliers) | Dates mixtes (`2025-03-01` / `01/03/2025`), noms d'ateliers incohérents (casse, espaces, accents), décimales à virgule, séparateur de milliers, doublons, réels manquants, atelier inconnu |
| `data/raw/production_raw.csv` | Unités produites, budget et réel, par mois | Dates mixtes, séparateur de milliers, un doublon |

## Pipeline

```
CSV bruts  ->  tables brutes (TEXT)  ->  nettoyage (SQL)  ->  modèle en étoile  ->  vues KPI  ->  CSV Power BI
```

| Script | Rôle |
|---|---|
| `sql/01_schema_et_referentiels.sql` | Tables brutes et référentiels (ateliers, natures de coûts) |
| `sql/02_nettoyage.sql` | Règles de nettoyage R1 à R6, table des rejets |
| `sql/03_modele_etoile.sql` | `dim_date`, `fact_couts`, `fact_production` |
| `sql/04_vues_kpi.sql` | Écarts mensuels, synthèse annuelle, coût unitaire, top dépassements |
| `sql/05_controles_qualite.sql` | Rapprochement brut / retenu / rejeté |
| `build.py` | Exécute le tout et exporte les CSV pour Power BI |

Les règles de gestion sont détaillées dans [`docs/regles_de_gestion.md`](docs/regles_de_gestion.md).

## Lancer le projet

```bash
python build.py        # Windows : py build.py
```

Aucune installation : bibliothèque standard Python uniquement. Le script génère les données si besoin, construit la base SQLite (`build/pilotage.db`) et écrit les CSV dans `data/powerbi/`.

## Contrôles qualité (sortie réelle)

| Contrôle | Valeur |
|---|---|
| Lignes brutes | 868 |
| Lignes retenues | 840 |
| Rejetées : doublons | 25 |
| Rejetées : atelier inconnu | 3 |
| Retenues avec réel manquant (signalées, non remplacées) | 7 |
| Écart de rapprochement (brut - retenu - rejeté) | 0 |

Le total des coûts réels a aussi été recalculé indépendamment en Python : il est identique à celui du SQL.

## Tableau de bord Power BI

![Vue d'ensemble](docs/images/page1_vue_densemble.png)
![Analyse des écarts](docs/images/page2_analyse_ecarts.png)
![Production et coût unitaire](docs/images/page3_production.png)
## Constats sur les données simulées

- **Usinage, énergie :** +7,4 % sur 2025 (environ +134 k€), concentré sur les mois d'hiver.
- **Logistique, sous-traitance :** dérive progressive en 2025, +6,6 % sur l'année.
- **Assemblage, maintenance :** pic de dépassement entre mai et septembre 2025 (+9,6 % sur l'année).
- Les autres lignes restent proches du budget : l'écart de 2025 se concentre sur trois postes.

## Limites et pistes

- Données simulées : les montants et les écarts n'ont pas de valeur économique réelle.
- Les lignes sans réel sont exclues du budget comparé (colonne `montant_budget_compare`) pour ne pas fausser les écarts, mais le coût unitaire du mois concerné reste sous-estimé (colonne `nb_lignes_reel_manquant`).
- Pistes : prévision de fin d'année (réel cumulé + budget restant), analyse prix / volume des écarts, alertes automatiques au-delà d'un seuil.

## Outils

SQL (SQLite, fonctions transposables à SQL Server et PostgreSQL), Python (bibliothèque standard), Power BI, DAX.
