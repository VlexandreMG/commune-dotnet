-- ============================================================
-- Table DEMANDEACTECONCERNE : la FILLE (format APJ, Oracle 11g)
-- A executer connecte en COMMUNE, apres 09_demandeacte.sql.
-- Id : DMC000001... (classe demande.DemandeActeConcerne)
-- Les personnes concernees par une demande, avec leur role.
-- Colonne de liaison vers la mere : iddemandeacte.
-- ============================================================

CREATE TABLE DEMANDEACTECONCERNE (
    id             VARCHAR2(100) PRIMARY KEY,
    iddemandeacte  VARCHAR2(100) NOT NULL REFERENCES DEMANDEACTE(id),
    idpersonne     VARCHAR2(100) NOT NULL REFERENCES PERSONNE(id),
    idroleacte     VARCHAR2(100) NOT NULL REFERENCES ROLEACTE(id),
    -- une personne n'apparait qu'une fois dans une meme demande
    CONSTRAINT uq_concerne_demande_personne UNIQUE (iddemandeacte, idpersonne)
);

CREATE INDEX ix_concerne_personne ON DEMANDEACTECONCERNE (idpersonne);

CREATE SEQUENCE SEQ_DEMANDEACTECONCERNE;

CREATE OR REPLACE FUNCTION GETSEQDEMANDEACTECONCERNE RETURN NUMBER IS r NUMBER;
BEGIN SELECT SEQ_DEMANDEACTECONCERNE.NEXTVAL INTO r FROM DUAL; RETURN r; END;
/
