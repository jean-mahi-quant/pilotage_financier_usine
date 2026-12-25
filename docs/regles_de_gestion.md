# Règles de gestion de nettoyage

Ces règles sont appliquées dans `sql/02_nettoyage.sql`. Chaque ligne écartée est conservée dans la table `rejets_couts` avec son motif, pour que rien ne disparaisse sans trace.

| N° | Règle | Pourquoi | Exemple |
|---|---|---|---|
| R1 | Les dates sont ramenées au 1er du mois, au format ISO `YYYY-MM-DD` | Deux formats coexistent dans la source | `01/03/2025` devient `2025-03-01` |
| R2 | Les noms d'ateliers sont normalisés (espaces retirés, majuscules, accents retirés) puis rapprochés du référentiel | Un même atelier apparaît sous plusieurs écritures | `" qualité "`, `QUALITÉ` et `Qualite` désignent le même atelier |
| R3 | Les montants sont nettoyés : espaces retirés, virgule décimale remplacée par un point, conversion en nombre | La source mélange `12345.67`, `12345,67` et `12 345,67` | `"92 700,00"` devient `92700.00` |
| R4 | Une ligne avec un atelier ou un compte absent du référentiel, ou sans budget, est rejetée | Elle ne peut pas être rattachée à un centre de coût | Atelier `Atelier Test` : 3 lignes rejetées |
| R5 | En cas de doublon (même mois, atelier, compte), on garde la première ligne | Une ligne comptée deux fois fausserait les totaux | 25 doublons rejetés |
| R6 | Un réel manquant reste à `NULL` et la ligne est marquée `reel_manquant = 1`. Il n'est jamais remplacé par 0 | Remplacer par 0 ferait croire à une économie de 100 % | 7 lignes concernées |

## Traitement des lignes sans réel dans les indicateurs

- Le budget de ces lignes est exclu du budget comparé (`montant_budget_compare`), afin que l'écart ne soit pas faussé.
- Le coût unitaire d'un mois comportant des lignes sans réel est sous-estimé : la vue `v_cout_unitaire` expose `nb_lignes_reel_manquant` pour le signaler.

## Contrôle de bout en bout

`sql/05_controles_qualite.sql` vérifie que : lignes brutes = lignes retenues + lignes rejetées, qu'il n'existe aucune clé en doublon dans `fact_couts`, et que chaque mois a une production.
