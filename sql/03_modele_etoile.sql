-- 03 : modèle en étoile pour Power BI (dim_entite et dim_compte viennent de 01)

DROP TABLE IF EXISTS dim_date;
CREATE TABLE dim_date AS
WITH mois AS (
    SELECT date_mois FROM stg_couts_valide
    UNION
    SELECT date_mois FROM stg_production
)
SELECT
    date_mois,
    CAST(substr(date_mois, 1, 4) AS INTEGER) AS annee,
    CAST(substr(date_mois, 6, 2) AS INTEGER) AS mois,
    'T' || ((CAST(substr(date_mois, 6, 2) AS INTEGER) + 2) / 3) AS trimestre,
    substr(date_mois, 1, 7) AS annee_mois,
    CASE substr(date_mois, 6, 2)
        WHEN '01' THEN 'Janvier'  WHEN '02' THEN 'Février'   WHEN '03' THEN 'Mars'
        WHEN '04' THEN 'Avril'    WHEN '05' THEN 'Mai'       WHEN '06' THEN 'Juin'
        WHEN '07' THEN 'Juillet'  WHEN '08' THEN 'Août'      WHEN '09' THEN 'Septembre'
        WHEN '10' THEN 'Octobre'  WHEN '11' THEN 'Novembre'  ELSE 'Décembre'
    END AS mois_nom
FROM mois
ORDER BY date_mois;

DROP TABLE IF EXISTS fact_couts;
CREATE TABLE fact_couts AS
SELECT
    s.date_mois,
    e.entite_id,
    c.compte_id,
    ROUND(s.montant_budget, 2) AS montant_budget,
    ROUND(s.montant_reel, 2)   AS montant_reel,
    s.reel_manquant,
    -- Budget comparable : exclu quand le réel est absent, pour ne pas fausser les écarts
    CASE WHEN s.reel_manquant = 0 THEN ROUND(s.montant_budget, 2) ELSE 0 END AS montant_budget_compare
FROM stg_couts_valide s
JOIN dim_entite e ON e.entite_cle  = s.entite_cle
JOIN dim_compte c ON c.compte_code = s.compte_code;

DROP TABLE IF EXISTS fact_production;
CREATE TABLE fact_production AS
SELECT date_mois, unites_budget, unites_reelles FROM stg_production;
