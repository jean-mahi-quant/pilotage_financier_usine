# Guide Power BI

Les fichiers à importer sont dans `data/powerbi/` (après `python build.py`) : `dim_date`, `dim_entite`, `dim_compte`, `fact_couts`, `fact_production`.

> Les mesures DAX ci-dessous n'ont pas été testées dans Power BI : vérifie les résultats avec la vue SQL `v_synthese_annuelle` (par exemple l'écart 2025 d'Usinage doit valoir environ +185 517 €).

## 1. Import

1. **Accueil → Obtenir les données → Texte/CSV**, importe les 5 fichiers (origine du fichier : UTF-8).
2. **Transformer les données** (Power Query) : vérifie le type des colonnes.
   - `date_mois` : type **Date**.
   - Montants (`montant_budget`, `montant_reel`, `montant_budget_compare`) : type **Nombre décimal**.
   - Si Power BI en français lit mal les décimales (`43621.16` pris pour du texte), fais un clic droit sur la colonne → **Changer le type → Utiliser les paramètres régionaux → Anglais (États-Unis)**.
3. **Fermer et appliquer**.

## 2. Modèle

Dans la vue **Modèle**, crée ces relations (plusieurs vers un, filtre dans un seul sens) :

| De (table de faits) | Vers (dimension) |
|---|---|
| `fact_couts[date_mois]` | `dim_date[date_mois]` |
| `fact_couts[entite_id]` | `dim_entite[entite_id]` |
| `fact_couts[compte_id]` | `dim_compte[compte_id]` |
| `fact_production[date_mois]` | `dim_date[date_mois]` |

Puis clic droit sur `dim_date` → **Marquer comme table de dates**, avec `date_mois`.

## 3. Mesures DAX

Crée une table de mesures (Accueil → Entrer des données → table vide nommée `_Mesures`).

```dax
Budget = SUM(fact_couts[montant_budget_compare])

Réel = SUM(fact_couts[montant_reel])

Écart = [Réel] - [Budget]

Écart % = DIVIDE([Écart], [Budget])

Taux de consommation = DIVIDE([Réel], [Budget])

Statut =
IF([Écart %] > 0.05, "Dépassement",
    IF([Écart %] < -0.05, "Sous-consommation", "Dans la cible"))

Réel YTD = TOTALYTD([Réel], dim_date[date_mois])

Budget YTD = TOTALYTD([Budget], dim_date[date_mois])

Réel N-1 = CALCULATE([Réel], SAMEPERIODLASTYEAR(dim_date[date_mois]))

Variation vs N-1 % = DIVIDE([Réel] - [Réel N-1], [Réel N-1])

Unités produites = SUM(fact_production[unites_reelles])

Coût unitaire usine =
DIVIDE(
    CALCULATE(SUM(fact_couts[montant_reel]), ALL(dim_entite), ALL(dim_compte)),
    [Unités produites]
)

Lignes sans réel = SUM(fact_couts[reel_manquant])
```

Le coût unitaire est une mesure de niveau usine : il ne se découpe pas par atelier, d'où le `ALL`.

## 4. Mise en page (3 pages)

**Page 1 : Vue d'ensemble**
- Cartes : Budget, Réel, Écart, Écart %.
- Courbes : Budget et Réel par mois.
- Histogramme : Écart par atelier.
- Segments (filtres) : année, trimestre, atelier.

**Page 2 : Analyse des écarts**
- Matrice : ateliers en lignes, natures de coûts en colonnes, valeurs = Écart %, avec mise en forme conditionnelle (rouge au-delà de +5 %, vert en dessous de -5 %).
- Barres : top 10 des postes en dépassement (atelier + nature).
- Tableau de détail : mois, atelier, compte, Budget, Réel, Écart, Statut.

**Page 3 : Production et coût unitaire**
- Courbe : Coût unitaire usine par mois.
- Colonnes : Unités produites.
- Carte : Lignes sans réel, avec une note « données manquantes » expliquant l'impact sur le coût unitaire.

## 5. Bonnes pratiques de restitution

- Un titre qui dit le message (« L'énergie d'Usinage dépasse son budget de 7 % en 2025 »), pas seulement l'intitulé du graphique.
- Les mêmes couleurs partout : rouge = dépassement, vert = sous-consommation, gris = dans la cible.
- Un visuel « Qualité des données » (lignes retenues, rejetées, sans réel) pour que le lecteur sache ce qu'il peut croire.
