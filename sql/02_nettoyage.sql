-- 02 : nettoyage des données brutes (voir docs/regles_de_gestion.md)
--   R1  Dates ramenées au 1er du mois, format ISO (YYYY-MM-DD)
--   R2  Entités : espaces supprimés, casse et accents neutralisés, puis rapprochement avec le référentiel
--   R3  Montants : espaces retirés, virgule décimale remplacée par un point, conversion en nombre
--   R4  Entité ou compte inconnu, ou budget manquant : ligne rejetée (table rejets_couts)
--   R5  Doublons (même mois, entité, compte) : on garde la première ligne, les autres sont rejetées
--   R6  Réel manquant : conservé à NULL et signalé (reel_manquant = 1), jamais remplacé par 0

DROP TABLE IF EXISTS stg_couts_norm;
CREATE TABLE stg_couts_norm AS
SELECT
    rowid AS rid,
    CASE WHEN periode LIKE '__/__/____'
         THEN substr(periode, 7, 4) || '-' || substr(periode, 4, 2) || '-01'
         ELSE substr(periode, 1, 7) || '-01'
    END AS date_mois,
    UPPER(REPLACE(REPLACE(TRIM(entite), 'é', 'e'), 'É', 'E')) AS entite_cle,
    UPPER(TRIM(compte)) AS compte_code,
    CAST(NULLIF(REPLACE(REPLACE(TRIM(montant_budget), ' ', ''), ',', '.'), '') AS REAL) AS montant_budget,
    CAST(NULLIF(REPLACE(REPLACE(TRIM(montant_reel),   ' ', ''), ',', '.'), '') AS REAL) AS montant_reel
FROM couts_raw;

-- Lignes valides (R4) numérotées pour repérer les doublons (R5)
DROP TABLE IF EXISTS stg_couts_rang;
CREATE TABLE stg_couts_rang AS
SELECT
    n.*,
    ROW_NUMBER() OVER (PARTITION BY date_mois, entite_cle, compte_code ORDER BY rid) AS rn
FROM stg_couts_norm n
WHERE entite_cle  IN (SELECT entite_cle  FROM dim_entite)
  AND compte_code IN (SELECT compte_code FROM dim_compte)
  AND montant_budget IS NOT NULL;

DROP TABLE IF EXISTS stg_couts_valide;
CREATE TABLE stg_couts_valide AS
SELECT
    rid, date_mois, entite_cle, compte_code, montant_budget, montant_reel,
    CASE WHEN montant_reel IS NULL THEN 1 ELSE 0 END AS reel_manquant      -- R6
FROM stg_couts_rang
WHERE rn = 1;

DROP TABLE IF EXISTS rejets_couts;
CREATE TABLE rejets_couts AS
SELECT rid, date_mois, entite_cle, compte_code, montant_budget, montant_reel,
       CASE
           WHEN entite_cle  NOT IN (SELECT entite_cle  FROM dim_entite)
             OR compte_code NOT IN (SELECT compte_code FROM dim_compte) THEN 'entite_ou_compte_inconnu'
           ELSE 'budget_manquant'
       END AS motif
FROM stg_couts_norm
WHERE NOT (entite_cle  IN (SELECT entite_cle  FROM dim_entite)
       AND compte_code IN (SELECT compte_code FROM dim_compte)
       AND montant_budget IS NOT NULL)
UNION ALL
SELECT rid, date_mois, entite_cle, compte_code, montant_budget, montant_reel, 'doublon'
FROM stg_couts_rang
WHERE rn > 1;

-- Production
DROP TABLE IF EXISTS stg_production;
CREATE TABLE stg_production AS
WITH norm AS (
    SELECT
        rowid AS rid,
        CASE WHEN periode LIKE '__/__/____'
             THEN substr(periode, 7, 4) || '-' || substr(periode, 4, 2) || '-01'
             ELSE substr(periode, 1, 7) || '-01'
        END AS date_mois,
        CAST(REPLACE(TRIM(unites_budget),  ' ', '') AS INTEGER) AS unites_budget,
        CAST(REPLACE(TRIM(unites_reelles), ' ', '') AS INTEGER) AS unites_reelles
    FROM production_raw
),
rang AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY date_mois ORDER BY rid) AS rn FROM norm
)
SELECT date_mois, unites_budget, unites_reelles FROM rang WHERE rn = 1;
