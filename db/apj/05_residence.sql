-- ============================================================
-- Table RESIDENCE (format APJ, Oracle 11g)
-- A executer connecte en COMMUNE, apres 04_personne.sql.
-- Id : RES000001, RES000002... (classe personne.Residence)
--
-- Historique des logements d'une personne : une ligne par sejour.
-- datefin vide = la personne habite encore ce logement.
-- ============================================================

CREATE TABLE RESIDENCE (
    id          VARCHAR2(100) PRIMARY KEY,
    idpersonne  VARCHAR2(100) NOT NULL REFERENCES PERSONNE(id),
    idlogement  VARCHAR2(100) NOT NULL REFERENCES LOGEMENT(id),
    datedebut   DATE NOT NULL,
    datefin     DATE,
    CONSTRAINT ck_residence_dates CHECK (datefin IS NULL OR datefin >= datedebut)
);

-- Une personne n'a qu'UNE residence en cours (datefin vide).
-- L'expression vaut idpersonne quand datefin est vide, et NULL sinon.
-- Oracle n'indexe pas les NULL : seules les residences en cours sont dans l'index,
-- et UNIQUE interdit d'en avoir deux pour la meme personne.
CREATE UNIQUE INDEX ux_residence_en_cours
    ON RESIDENCE (CASE WHEN datefin IS NULL THEN idpersonne END);

-- Pour retrouver vite les habitants d'un logement
CREATE INDEX ix_residence_logement ON RESIDENCE (idlogement);

CREATE SEQUENCE SEQ_RESIDENCE;

CREATE OR REPLACE FUNCTION GETSEQRESIDENCE RETURN NUMBER IS r NUMBER;
BEGIN SELECT SEQ_RESIDENCE.NEXTVAL INTO r FROM DUAL; RETURN r; END;
/
