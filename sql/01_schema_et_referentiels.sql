-- 01 : tables brutes (tout en TEXT, comme à la sortie d'un export) + référentiels
-- Dialecte : SQLite. Les fonctions (TRIM, REPLACE, ROW_NUMBER, CAST) existent aussi en SQL Server / PostgreSQL.

DROP TABLE IF EXISTS couts_raw;
CREATE TABLE couts_raw (
    periode        TEXT,
    entite         TEXT,
    compte         TEXT,
    montant_budget TEXT,
    montant_reel   TEXT
);

DROP TABLE IF EXISTS production_raw;
CREATE TABLE production_raw (
    periode        TEXT,
    unites_budget  TEXT,
    unites_reelles TEXT
);

-- Référentiel des centres de coûts (clé normalisée : majuscules, sans accent)
DROP TABLE IF EXISTS dim_entite;
CREATE TABLE dim_entite (
    entite_id   INTEGER PRIMARY KEY,
    entite_cle  TEXT UNIQUE NOT NULL,
    entite_nom  TEXT NOT NULL,
    type_centre TEXT NOT NULL
);
INSERT INTO dim_entite VALUES
    (1, 'USINAGE',     'Usinage',     'Production'),
    (2, 'ASSEMBLAGE',  'Assemblage',  'Production'),
    (3, 'LOGISTIQUE',  'Logistique',  'Support industriel'),
    (4, 'QUALITE',     'Qualité',     'Support industriel'),
    (5, 'MAINTENANCE', 'Maintenance', 'Support industriel'),
    (6, 'SUPPORT',     'Support',     'Fonctions support');

-- Référentiel des natures de coûts
DROP TABLE IF EXISTS dim_compte;
CREATE TABLE dim_compte (
    compte_id      INTEGER PRIMARY KEY,
    compte_code    TEXT UNIQUE NOT NULL,
    compte_libelle TEXT NOT NULL,
    nature         TEXT NOT NULL
);
INSERT INTO dim_compte VALUES
    (1, 'MAT', 'Matières premières', 'Variable'),
    (2, 'MO',  'Main d''oeuvre',     'Semi-variable'),
    (3, 'ENE', 'Énergie',            'Variable'),
    (4, 'MNT', 'Maintenance',        'Fixe'),
    (5, 'SST', 'Sous-traitance',     'Variable'),
    (6, 'FGX', 'Frais généraux',     'Fixe');
