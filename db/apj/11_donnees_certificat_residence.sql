-- ============================================================
-- Donnees de reference pour le premier acte : le certificat de residence
-- A executer connecte en COMMUNE, apres 10_demandeacteconcerne.sql.
-- Repris de db/03_donnees_reference.sql.
-- ⚠ Le PRIX est un exemple : le remplacer par le tarif officiel.
-- Les ids passent par les fonctions GETSEQ... (jamais ecrits en dur).
-- ============================================================

SET DEFINE OFF

INSERT INTO ROLEACTE (id, libelle)
VALUES ('ROL' || LPAD(GETSEQROLEACTE, 6, '0'), 'Titulaire');

INSERT INTO ACTE (id, libelle, prix)
VALUES ('ACT' || LPAD(GETSEQACTE, 6, '0'), 'Certificat de résidence', 1000);

-- Le certificat de residence attend exactement 1 Titulaire
INSERT INTO ACTEROLE (id, idacte, idroleacte, nombre)
VALUES ('ACR' || LPAD(GETSEQACTEROLE, 6, '0'),
        (SELECT id FROM ACTE     WHERE libelle = 'Certificat de résidence'),
        (SELECT id FROM ROLEACTE WHERE libelle = 'Titulaire'),
        1);

COMMIT;
