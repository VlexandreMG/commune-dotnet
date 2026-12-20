-- ============================================================
-- Table ACTE (format APJ, Oracle 11g)
-- A executer connecte en COMMUNE, apres 05_residence.sql.
-- Id : ACT000001... (classe acte.Acte)
-- Un type d'acte : certificat de residence, acte de naissance...
-- prix = prix ACTUEL. Le prix paye est recopie dans DEMANDEACTE.montant.
-- ============================================================

CREATE TABLE ACTE (
    id       VARCHAR2(100) PRIMARY KEY,
    libelle  VARCHAR2(100) NOT NULL UNIQUE,
    prix     NUMBER(12,2) NOT NULL CHECK (prix >= 0)
);

CREATE SEQUENCE SEQ_ACTE;

CREATE OR REPLACE FUNCTION GETSEQACTE RETURN NUMBER IS r NUMBER;
BEGIN SELECT SEQ_ACTE.NEXTVAL INTO r FROM DUAL; RETURN r; END;
/
