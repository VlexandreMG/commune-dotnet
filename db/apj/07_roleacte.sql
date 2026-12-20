-- ============================================================
-- Table ROLEACTE (format APJ, Oracle 11g)
-- A executer connecte en COMMUNE, apres 06_acte.sql.
-- Id : ROL000001... (classe acte.RoleActe)
-- Le role d'une personne dans un acte : Titulaire, Enfant, Epoux...
-- (nommee ROLEACTE pour ne pas confondre avec ROLES, les roles des comptes APJ)
-- ============================================================

CREATE TABLE ROLEACTE (
    id       VARCHAR2(100) PRIMARY KEY,
    libelle  VARCHAR2(50) NOT NULL UNIQUE
);

CREATE SEQUENCE SEQ_ROLEACTE;

CREATE OR REPLACE FUNCTION GETSEQROLEACTE RETURN NUMBER IS r NUMBER;
BEGIN SELECT SEQ_ROLEACTE.NEXTVAL INTO r FROM DUAL; RETURN r; END;
/
