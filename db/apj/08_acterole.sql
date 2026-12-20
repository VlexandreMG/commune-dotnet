-- ============================================================
-- Table ACTEROLE (format APJ, Oracle 11g)
-- A executer connecte en COMMUNE, apres 07_roleacte.sql.
-- Id : ACR000001... (classe acte.ActeRole)
-- Les roles attendus par un acte, avec le nombre exact de personnes.
-- Ex. : certificat de residence -> 1 Titulaire.
-- ============================================================

CREATE TABLE ACTEROLE (
    id          VARCHAR2(100) PRIMARY KEY,
    idacte      VARCHAR2(100) NOT NULL REFERENCES ACTE(id),
    idroleacte  VARCHAR2(100) NOT NULL REFERENCES ROLEACTE(id),
    nombre      NUMBER(3) NOT NULL CHECK (nombre > 0),
    CONSTRAINT uq_acterole_acte_role UNIQUE (idacte, idroleacte)
);

CREATE SEQUENCE SEQ_ACTEROLE;

CREATE OR REPLACE FUNCTION GETSEQACTEROLE RETURN NUMBER IS r NUMBER;
BEGIN SELECT SEQ_ACTEROLE.NEXTVAL INTO r FROM DUAL; RETURN r; END;
/
