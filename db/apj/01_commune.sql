-- ============================================================
-- Table COMMUNE (format APJ, Oracle 11g)
-- A executer connecte en COMMUNE, apres db/socle/.
-- Id : COM000001, COM000002... (classe territoire.Commune)
-- ============================================================

CREATE TABLE COMMUNE (
    id       VARCHAR2(100) PRIMARY KEY,
    libelle  VARCHAR2(100) NOT NULL UNIQUE
);

CREATE SEQUENCE SEQ_COMMUNE;

CREATE OR REPLACE FUNCTION GETSEQCOMMUNE RETURN NUMBER IS r NUMBER;
BEGIN SELECT SEQ_COMMUNE.NEXTVAL INTO r FROM DUAL; RETURN r; END;
/
