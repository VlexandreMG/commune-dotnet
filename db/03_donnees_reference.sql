-- =====================================================================
--  Données de référence : rôles, actes, informations et paramétrage
--
--  À exécuter connecté en tant que COMMUNE :
--    sqlplus commune/<mot_de_passe>@<service> @db/03_donnees_reference.sql
--  (client en UTF-8 pour les accents, ex. NLS_LANG=AMERICAN_AMERICA.AL32UTF8)
--
--  ⚠ Les PRIX ci-dessous sont des exemples : remplacez-les par les tarifs officiels
--    avant la mise en service (acte.prix ET histo_acte.prix).
-- =====================================================================

WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF

-- Rôles des personnes concernées (pb 3).
INSERT INTO role (libelle) VALUES ('Enfant');
INSERT INTO role (libelle) VALUES ('Époux');
INSERT INTO role (libelle) VALUES ('Épouse');
INSERT INTO role (libelle) VALUES ('Défunt');
-- Titulaire : la personne concernée par un acte individuel (résidence, CIN...).
INSERT INTO role (libelle) VALUES ('Titulaire');

-- Actes (prix d'exemple).
INSERT INTO acte (libelle, prix) VALUES ('Acte de naissance',         2000);
INSERT INTO acte (libelle, prix) VALUES ('Acte de décès',             2000);
INSERT INTO acte (libelle, prix) VALUES ('Acte de mariage',           5000);
INSERT INTO acte (libelle, prix) VALUES ('Acte de divorce',           5000);
INSERT INTO acte (libelle, prix) VALUES ('Certificat de résidence',   1000);
INSERT INTO acte (libelle, prix) VALUES ('Changement de résidence',   1000);
INSERT INTO acte (libelle, prix) VALUES ('Certification conforme',     500);
INSERT INTO acte (libelle, prix) VALUES ('Légalisation de signature',  500);
INSERT INTO acte (libelle, prix) VALUES ('Demande de CIN',            1000);

-- Premier prix de chaque acte dans l'historique (pb 1).
INSERT INTO histo_acte (id_acte, prix, date_debut)
SELECT id, prix, DATE '2026-01-01' FROM acte;

-- Rôles attendus par acte, avec le nombre exact de personnes (pb 3).
-- (une ligne par insertion : en Oracle, des littéraux combinés par UNION sont de type CHAR,
--  complétés par des espaces, et ne correspondraient plus aux libellés)
INSERT INTO acte_role (id_acte, id_role, nombre) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Acte de naissance'), (SELECT id FROM role WHERE libelle = 'Enfant'), 1);
INSERT INTO acte_role (id_acte, id_role, nombre) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Acte de décès'), (SELECT id FROM role WHERE libelle = 'Défunt'), 1);
INSERT INTO acte_role (id_acte, id_role, nombre) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Acte de mariage'), (SELECT id FROM role WHERE libelle = 'Époux'), 1);
INSERT INTO acte_role (id_acte, id_role, nombre) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Acte de mariage'), (SELECT id FROM role WHERE libelle = 'Épouse'), 1);
INSERT INTO acte_role (id_acte, id_role, nombre) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Acte de divorce'), (SELECT id FROM role WHERE libelle = 'Époux'), 1);
INSERT INTO acte_role (id_acte, id_role, nombre) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Acte de divorce'), (SELECT id FROM role WHERE libelle = 'Épouse'), 1);
INSERT INTO acte_role (id_acte, id_role, nombre) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Certificat de résidence'), (SELECT id FROM role WHERE libelle = 'Titulaire'), 1);
INSERT INTO acte_role (id_acte, id_role, nombre) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Changement de résidence'), (SELECT id FROM role WHERE libelle = 'Titulaire'), 1);
INSERT INTO acte_role (id_acte, id_role, nombre) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Certification conforme'), (SELECT id FROM role WHERE libelle = 'Titulaire'), 1);
INSERT INTO acte_role (id_acte, id_role, nombre) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Légalisation de signature'), (SELECT id FROM role WHERE libelle = 'Titulaire'), 1);
INSERT INTO acte_role (id_acte, id_role, nombre) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Demande de CIN'), (SELECT id FROM role WHERE libelle = 'Titulaire'), 1);

-- Informations propres à chaque acte.
-- Ce qui est déjà dans une table (nom, parents, date de naissance, logement,
-- conjoint...) n'est pas répété ici.
INSERT INTO informations (libelle) VALUES ('Heure de naissance');
INSERT INTO informations (libelle) VALUES ('Heure du décès');
INSERT INTO informations (libelle) VALUES ('Lieu du décès');
INSERT INTO informations (libelle) VALUES ('Cause du décès');
INSERT INTO informations (libelle) VALUES ('Motif de la demande');
INSERT INTO informations (libelle) VALUES ('Document concerné');

INSERT INTO acte_info (id_acte, id_informations) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Acte de naissance'), (SELECT id FROM informations WHERE libelle = 'Heure de naissance'));
INSERT INTO acte_info (id_acte, id_informations) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Acte de décès'), (SELECT id FROM informations WHERE libelle = 'Heure du décès'));
INSERT INTO acte_info (id_acte, id_informations) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Acte de décès'), (SELECT id FROM informations WHERE libelle = 'Lieu du décès'));
INSERT INTO acte_info (id_acte, id_informations) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Acte de décès'), (SELECT id FROM informations WHERE libelle = 'Cause du décès'));
INSERT INTO acte_info (id_acte, id_informations) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Certificat de résidence'), (SELECT id FROM informations WHERE libelle = 'Motif de la demande'));
INSERT INTO acte_info (id_acte, id_informations) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Certification conforme'), (SELECT id FROM informations WHERE libelle = 'Document concerné'));
INSERT INTO acte_info (id_acte, id_informations) VALUES (
    (SELECT id FROM acte WHERE libelle = 'Légalisation de signature'), (SELECT id FROM informations WHERE libelle = 'Document concerné'));

COMMIT;
