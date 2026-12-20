-- Active: 1797801581467@@@443@jdbcoraclethin@127.0.0.11521EE@COMMUNE
-- ============================================================
-- Table FOKONTANY (format APJ, Oracle 11g)
-- A executer connecte en COMMUNE, apres 01_commune.sql.
-- Id : FKT000001, FKT000002... (classe territoire.Fokontany)
-- ============================================================

CREATE TABLE FOKONTANY (
    id         VARCHAR2(100) PRIMARY KEY,
    libelle    VARCHAR2(100) NOT NULL,
    idcommune  VARCHAR2(100) NOT NULL REFERENCES COMMUNE(id),
    -- deux fokontany d'une meme commune ne portent pas le meme nom
    CONSTRAINT uq_fokontany_commune_libelle UNIQUE (idcommune, libelle)
);

CREATE SEQUENCE SEQ_FOKONTANY;

CREATE OR REPLACE FUNCTION GETSEQFOKONTANY RETURN NUMBER IS r NUMBER;
BEGIN SELECT SEQ_FOKONTANY.NEXTVAL INTO r FROM DUAL; RETURN r; END;
/
