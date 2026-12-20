-- ============================================================
-- Table LOGEMENT (format APJ, Oracle 11g)
-- A executer connecte en COMMUNE, apres 02_fokontany.sql.
-- Id : LOG000001, LOG000002... (classe territoire.Logement)
-- ============================================================

CREATE TABLE LOGEMENT (
    id           VARCHAR2(100) PRIMARY KEY,
    libelle      VARCHAR2(150) NOT NULL,
    idfokontany  VARCHAR2(100) NOT NULL REFERENCES FOKONTANY(id),
    -- coordonnees GPS du logement (en degres)
    latitude     NUMBER(9,6) CHECK (latitude  BETWEEN -90  AND 90),
    longitude    NUMBER(9,6) CHECK (longitude BETWEEN -180 AND 180)
);

CREATE SEQUENCE SEQ_LOGEMENT;

CREATE OR REPLACE FUNCTION GETSEQLOGEMENT RETURN NUMBER IS r NUMBER;
BEGIN SELECT SEQ_LOGEMENT.NEXTVAL INTO r FROM DUAL; RETURN r; END;
/
