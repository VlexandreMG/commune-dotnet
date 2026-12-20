-- ============================================================
-- Table DEMANDEACTE : la MERE (format APJ, Oracle 11g)
-- A executer connecte en COMMUNE, apres 08_acterole.sql.
-- Id : DMA000001... (classe demande.DemandeActe)
--
-- idcommune : la mairie qui delivre l'acte et encaisse l'argent. Remplie par
--             l'application : commune de residence actuelle du (premier) concerne.
-- montant   : prix de l'acte recopie au moment de la demande (garde le prix paye
--             meme si le prix de l'acte change plus tard).
-- etat      : 1 = creee (en attente), 11 = validee (acte delivre),
--             10 = rejetee (refusee), 0 = annulee.  (valeurs de ConstanteEtat d'APJ)
-- ============================================================

CREATE TABLE DEMANDEACTE (
    id           VARCHAR2(100) PRIMARY KEY,
    idacte       VARCHAR2(100) NOT NULL REFERENCES ACTE(id),
    iddemandeur  VARCHAR2(100) NOT NULL REFERENCES PERSONNE(id),
    idcommune    VARCHAR2(100) NOT NULL REFERENCES COMMUNE(id),
    daty         DATE DEFAULT TRUNC(SYSDATE) NOT NULL,
    montant      NUMBER(12,2) NOT NULL CHECK (montant >= 0),
    etat         NUMBER(2) DEFAULT 1 NOT NULL CHECK (etat IN (0, 1, 10, 11))
);

-- Pour les tableaux de bord (recette par commune et par date) et la fiche personne
CREATE INDEX ix_demandeacte_commune_daty ON DEMANDEACTE (idcommune, daty);
CREATE INDEX ix_demandeacte_demandeur    ON DEMANDEACTE (iddemandeur);

CREATE SEQUENCE SEQ_DEMANDEACTE;

CREATE OR REPLACE FUNCTION GETSEQDEMANDEACTE RETURN NUMBER IS r NUMBER;
BEGIN SELECT SEQ_DEMANDEACTE.NEXTVAL INTO r FROM DUAL; RETURN r; END;
/
