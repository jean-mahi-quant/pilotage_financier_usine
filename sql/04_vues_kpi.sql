-- 04 : vues d'analyse (seuil de dépassement : +5 % du budget)

DROP VIEW IF EXISTS v_ecarts_mensuels;
CREATE VIEW v_ecarts_mensuels AS
SELECT
    f.date_mois,
    e.entite_nom,
    c.compte_libelle,
    f.montant_budget_compare AS budget,
    f.montant_reel           AS reel,
    f.montant_reel - f.montant_budget_compare AS ecart,
    ROUND(100.0 * (f.montant_reel - f.montant_budget_compare) / f.montant_budget_compare, 1) AS ecart_pct,
    CASE
        WHEN f.montant_reel > f.montant_budget_compare * 1.05 THEN 'Dépassement'
        WHEN f.montant_reel < f.montant_budget_compare * 0.95 THEN 'Sous-consommation'
        ELSE 'Dans la cible'
    END AS statut
FROM fact_couts f
JOIN dim_entite e ON e.entite_id = f.entite_id
JOIN dim_compte c ON c.compte_id = f.compte_id
WHERE f.reel_manquant = 0;

DROP VIEW IF EXISTS v_synthese_annuelle;
CREATE VIEW v_synthese_annuelle AS
SELECT
    d.annee,
    e.entite_nom,
    ROUND(SUM(f.montant_budget_compare)) AS budget,
    ROUND(SUM(f.montant_reel))           AS reel,
    ROUND(SUM(f.montant_reel) - SUM(f.montant_budget_compare)) AS ecart,
    ROUND(100.0 * (SUM(f.montant_reel) - SUM(f.montant_budget_compare)) / SUM(f.montant_budget_compare), 1) AS ecart_pct
FROM fact_couts f
JOIN dim_date   d ON d.date_mois  = f.date_mois
JOIN dim_entite e ON e.entite_id  = f.entite_id
WHERE f.reel_manquant = 0
GROUP BY d.annee, e.entite_nom;

-- Coût unitaire usine = coûts réels du mois / unités produites
-- (nb_lignes_reel_manquant > 0 : le coût du mois est sous-estimé)
DROP VIEW IF EXISTS v_cout_unitaire;
CREATE VIEW v_cout_unitaire AS
SELECT
    p.date_mois,
    p.unites_reelles,
    ROUND(SUM(f.montant_reel)) AS cout_reel_total,
    ROUND(SUM(f.montant_reel) / p.unites_reelles, 2) AS cout_unitaire_reel,
    ROUND(SUM(f.montant_budget) / p.unites_budget, 2) AS cout_unitaire_budget,
    SUM(f.reel_manquant) AS nb_lignes_reel_manquant
FROM fact_production p
JOIN fact_couts f ON f.date_mois = p.date_mois
GROUP BY p.date_mois, p.unites_reelles, p.unites_budget;

DROP VIEW IF EXISTS v_top_depassements_2025;
CREATE VIEW v_top_depassements_2025 AS
SELECT entite_nom, compte_libelle,
       ROUND(SUM(ecart)) AS ecart_cumule_2025,
       ROUND(100.0 * SUM(ecart) / SUM(budget), 1) AS ecart_pct
FROM v_ecarts_mensuels
WHERE date_mois >= '2025-01-01'
GROUP BY entite_nom, compte_libelle
ORDER BY ecart_cumule_2025 DESC
LIMIT 10;
