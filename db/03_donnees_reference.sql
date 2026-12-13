-- =====================================================================
--  Données de référence : rôles, actes, informations et paramétrage
--
--  Exécution :  psql -d commune -f db/03_donnees_reference.sql
--
--  ⚠ Les PRIX ci-dessous sont des exemples : remplacez-les par les tarifs officiels
--    avant la mise en service (acte.prix ET histo_acte.prix).
-- =====================================================================

BEGIN;

INSERT INTO role (libelle) VALUES
    ('Enfant'),
    ('Époux'),
    ('Épouse'),
    ('Défunt'),
    ('Titulaire');   -- la personne concernée par un acte individuel (résidence, CIN...)

INSERT INTO acte (libelle, prix) VALUES
    ('Acte de naissance',        2000),
    ('Acte de décès',            2000),
    ('Acte de mariage',          5000),
    ('Acte de divorce',          5000),
    ('Certificat de résidence',  1000),
    ('Changement de résidence',  1000),
    ('Certification conforme',    500),
    ('Légalisation de signature', 500),
    ('Demande de CIN',           1000);

-- Premier prix de chaque acte dans l'historique (pb 1).
INSERT INTO histo_acte (id_acte, prix, date_debut)
SELECT id, prix, DATE '2026-01-01' FROM acte;

-- Rôles attendus par acte (pb 3).
INSERT INTO acte_role (id_acte, id_role, nombre)
SELECT a.id, r.id, 1
FROM (VALUES
        ('Acte de naissance',         'Enfant'),
        ('Acte de décès',             'Défunt'),
        ('Acte de mariage',           'Époux'),
        ('Acte de mariage',           'Épouse'),
        ('Acte de divorce',           'Époux'),
        ('Acte de divorce',           'Épouse'),
        ('Certificat de résidence',   'Titulaire'),
        ('Changement de résidence',   'Titulaire'),
        ('Certification conforme',    'Titulaire'),
        ('Légalisation de signature', 'Titulaire'),
        ('Demande de CIN',            'Titulaire')
     ) AS v(acte, role)
JOIN acte a ON a.libelle = v.acte
JOIN role r ON r.libelle = v.role;

-- Informations propres à chaque acte.
-- Ce qui est déjà dans une table (nom, parents, date de naissance, logement,
-- conjoint...) n'est pas répété ici.
INSERT INTO informations (libelle) VALUES
    ('Heure de naissance'),
    ('Heure du décès'),
    ('Lieu du décès'),
    ('Cause du décès'),
    ('Motif de la demande'),
    ('Document concerné');

INSERT INTO acte_info (id_acte, id_informations)
SELECT a.id, i.id
FROM (VALUES
        ('Acte de naissance',         'Heure de naissance'),
        ('Acte de décès',             'Heure du décès'),
        ('Acte de décès',             'Lieu du décès'),
        ('Acte de décès',             'Cause du décès'),
        ('Certificat de résidence',   'Motif de la demande'),
        ('Certification conforme',    'Document concerné'),
        ('Légalisation de signature', 'Document concerné')
     ) AS v(acte, info)
JOIN acte a         ON a.libelle = v.acte
JOIN informations i ON i.libelle = v.info;

COMMIT;
