-- ============================================================
-- Table PERSONNE (format APJ, Oracle 11g)
-- A executer connecte en COMMUNE, apres 03_logement.sql.
-- Id : PRS000001, PRS000002... (classe personne.Personne)
-- Le logement d'une personne n'est PAS ici : il est dans RESIDENCE
-- (historique des logements, avec date de debut et de fin).
-- ============================================================

CREATE TABLE PERSONNE (
    id             VARCHAR2(100) PRIMARY KEY,
    nom            VARCHAR2(100) NOT NULL,
    prenom         VARCHAR2(150),
    sexe           CHAR(1) NOT NULL CHECK (sexe IN ('M', 'F')),
    datenaissance  DATE,                          -- parfois inconnue (personne venue d'ailleurs)
    lieunaissance  VARCHAR2(150),
    datedeces      DATE,                          -- vide tant que la personne est vivante
    cin            VARCHAR2(12) UNIQUE,           -- vide pour un enfant
    idpere         VARCHAR2(100) REFERENCES PERSONNE(id),
    idmere         VARCHAR2(100) REFERENCES PERSONNE(id),
    CONSTRAINT ck_personne_dates CHECK (datedeces IS NULL OR datenaissance IS NULL
                                        OR datedeces >= datenaissance),
    CONSTRAINT ck_personne_pere  CHECK (idpere IS NULL OR idpere <> id),
    CONSTRAINT ck_personne_mere  CHECK (idmere IS NULL OR idmere <> id)
);

CREATE SEQUENCE SEQ_PERSONNE;

CREATE OR REPLACE FUNCTION GETSEQPERSONNE RETURN NUMBER IS r NUMBER;
BEGIN SELECT SEQ_PERSONNE.NEXTVAL INTO r FROM DUAL; RETURN r; END;
/
