-- 05 : contrôles qualité (rapprochement entre données brutes, retenues et rejetées)

DROP TABLE IF EXISTS controle_qualite;
CREATE TABLE controle_qualite (controle TEXT, valeur INTEGER);

INSERT INTO controle_qualite VALUES
    ('Lignes brutes (couts_raw)',               (SELECT COUNT(*) FROM couts_raw)),
    ('Lignes retenues (fact_couts)',            (SELECT COUNT(*) FROM fact_couts)),
    ('Lignes rejetées - doublons',              (SELECT COUNT(*) FROM rejets_couts WHERE motif = 'doublon')),
    ('Lignes rejetées - entité/compte inconnu', (SELECT COUNT(*) FROM rejets_couts WHERE motif = 'entite_ou_compte_inconnu')),
    ('Lignes rejetées - budget manquant',       (SELECT COUNT(*) FROM rejets_couts WHERE motif = 'budget_manquant')),
    ('Lignes retenues avec réel manquant',      (SELECT COUNT(*) FROM fact_couts WHERE reel_manquant = 1)),
    ('Écart de rapprochement (doit valoir 0)',
        (SELECT COUNT(*) FROM couts_raw) - (SELECT COUNT(*) FROM fact_couts) - (SELECT COUNT(*) FROM rejets_couts)),
    ('Clés en doublon dans fact_couts (doit valoir 0)',
        (SELECT COUNT(*) FROM (SELECT date_mois, entite_id, compte_id FROM fact_couts
                               GROUP BY 1, 2, 3 HAVING COUNT(*) > 1))),
    ('Mois sans production (doit valoir 0)',
        (SELECT COUNT(*) FROM dim_date d LEFT JOIN fact_production p ON p.date_mois = d.date_mois
         WHERE p.date_mois IS NULL));
