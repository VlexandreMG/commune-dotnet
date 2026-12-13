-- =====================================================================
--  Gestion de commune : schéma PostgreSQL
--  Conception : docs/commune.md, corrections : docs/problemes-conception.md
--
--  Exécution :  psql -d commune -f db/01_schema.sql
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
--  Découpage territorial : Commune > Fokontany > Logement
--  Contient aussi les communes extérieures (personnes externes, pb 4).
-- ---------------------------------------------------------------------

CREATE TABLE commune (
    id       SERIAL PRIMARY KEY,
    libelle  VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE fokontany (
    id          SERIAL PRIMARY KEY,
    libelle     VARCHAR(100) NOT NULL,
    id_commune  INTEGER NOT NULL REFERENCES commune(id),
    UNIQUE (id_commune, libelle)
);

CREATE TABLE logement (
    id            SERIAL PRIMARY KEY,
    libelle       VARCHAR(150) NOT NULL,
    id_fokontany  INTEGER NOT NULL REFERENCES fokontany(id),
    latitude      NUMERIC(9,6) CHECK (latitude  BETWEEN -90  AND 90),
    longitude     NUMERIC(9,6) CHECK (longitude BETWEEN -180 AND 180)
);

-- ---------------------------------------------------------------------
--  Personnes
-- ---------------------------------------------------------------------

CREATE TABLE personne (
    id              SERIAL PRIMARY KEY,
    nom             VARCHAR(100) NOT NULL,
    prenom          VARCHAR(150),
    sexe            CHAR(1) NOT NULL CHECK (sexe IN ('M', 'F')),
    date_naissance  DATE,                       -- parfois inconnue pour une personne externe
    lieu_naissance  VARCHAR(150),
    date_deces      DATE,
    cin             VARCHAR(12) UNIQUE,         -- nullable : un enfant n'a pas de CIN (pb 4)
    id_pere         INTEGER REFERENCES personne(id),
    id_mere         INTEGER REFERENCES personne(id),
    CHECK (date_deces IS NULL OR date_naissance IS NULL OR date_deces >= date_naissance),
    CHECK (id_pere IS NULL OR id_pere <> id),
    CHECK (id_mere IS NULL OR id_mere <> id)
);

-- Historique des logements d'une personne (pb 2).
-- date_fin NULL = la personne habite encore ce logement.
CREATE TABLE residence (
    id           SERIAL PRIMARY KEY,
    id_personne  INTEGER NOT NULL REFERENCES personne(id),
    id_logement  INTEGER NOT NULL REFERENCES logement(id),
    date_debut   DATE NOT NULL,
    date_fin     DATE,
    CHECK (date_fin IS NULL OR date_fin >= date_debut)
);

-- Une personne n'a qu'une seule résidence en cours.
CREATE UNIQUE INDEX ux_residence_en_cours ON residence(id_personne) WHERE date_fin IS NULL;

-- Historique des mariages (pb 2).
-- date_fin NULL = toujours mariés ; motif_fin = 'divorce' ou 'décès'.
CREATE TABLE mariage (
    id                    SERIAL PRIMARY KEY,
    id_personne1          INTEGER NOT NULL REFERENCES personne(id),
    id_personne2          INTEGER NOT NULL REFERENCES personne(id),
    date_mariage          DATE NOT NULL,
    date_fin              DATE,
    motif_fin             VARCHAR(10),
    id_demandeur_divorce  INTEGER REFERENCES personne(id),
    CONSTRAINT ck_mariage_personnes_differentes CHECK (id_personne1 <> id_personne2),
    CONSTRAINT ck_mariage_dates CHECK (date_fin IS NULL OR date_fin >= date_mariage),
    CONSTRAINT ck_mariage_motif CHECK (motif_fin IS NULL OR motif_fin IN ('divorce', 'décès')),
    CONSTRAINT ck_mariage_fin_et_motif CHECK ((date_fin IS NULL) = (motif_fin IS NULL)),
    -- IS NOT DISTINCT FROM et non "=" : avec motif_fin NULL, "=" donnerait NULL,
    -- et un CHECK qui vaut NULL est accepté par PostgreSQL.
    CONSTRAINT ck_mariage_demandeur_divorce CHECK (
        id_demandeur_divorce IS NULL
        OR (motif_fin IS NOT DISTINCT FROM 'divorce'
            AND id_demandeur_divorce IN (id_personne1, id_personne2)))
);

-- ---------------------------------------------------------------------
--  Actes et leur paramétrage
-- ---------------------------------------------------------------------

-- prix = prix actuel, le même pour toutes les communes (pb 4).
CREATE TABLE acte (
    id       SERIAL PRIMARY KEY,
    libelle  VARCHAR(100) NOT NULL UNIQUE,
    prix     NUMERIC(12,2) NOT NULL CHECK (prix >= 0)
);

-- Historique des prix : une ligne par changement de prix, premier prix compris (pb 1).
CREATE TABLE histo_acte (
    id          SERIAL PRIMARY KEY,
    id_acte     INTEGER NOT NULL REFERENCES acte(id),
    prix        NUMERIC(12,2) NOT NULL CHECK (prix >= 0),
    date_debut  DATE NOT NULL,
    UNIQUE (id_acte, date_debut)
);

-- Rôle d'une personne concernée par un acte : Enfant, Époux, Épouse, Défunt... (pb 3)
CREATE TABLE role (
    id       SERIAL PRIMARY KEY,
    libelle  VARCHAR(50) NOT NULL UNIQUE
);

-- Rôles attendus par acte, avec le nombre exact de personnes (pb 3).
CREATE TABLE acte_role (
    id       SERIAL PRIMARY KEY,
    id_acte  INTEGER NOT NULL REFERENCES acte(id),
    id_role  INTEGER NOT NULL REFERENCES role(id),
    nombre   INTEGER NOT NULL CHECK (nombre > 0),
    UNIQUE (id_acte, id_role)
);

-- Informations propres à chaque acte : heure de naissance, cause du décès...
CREATE TABLE informations (
    id       SERIAL PRIMARY KEY,
    libelle  VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE acte_info (
    id               SERIAL PRIMARY KEY,
    id_acte          INTEGER NOT NULL REFERENCES acte(id),
    id_informations  INTEGER NOT NULL REFERENCES informations(id),
    UNIQUE (id_acte, id_informations)
);

-- ---------------------------------------------------------------------
--  Utilisateurs : chaque agent est rattaché à sa commune (pb 4)
-- ---------------------------------------------------------------------

CREATE TABLE utilisateur (
    id            SERIAL PRIMARY KEY,
    nom           VARCHAR(150) NOT NULL,
    login         VARCHAR(50)  NOT NULL UNIQUE,
    mot_de_passe  VARCHAR(255) NOT NULL,        -- hash (ex. BCrypt), jamais le mot de passe en clair
    id_commune    INTEGER NOT NULL REFERENCES commune(id)
);

-- ---------------------------------------------------------------------
--  Demandes d'acte
-- ---------------------------------------------------------------------

-- id_commune = commune dont la mairie délivre l'acte et encaisse l'argent (pb 4).
-- montant    = prix payé, recopié au moment de la demande (pb 1).
CREATE TABLE demande_acte (
    id            SERIAL PRIMARY KEY,
    id_acte       INTEGER NOT NULL REFERENCES acte(id),
    id_demandeur  INTEGER NOT NULL REFERENCES personne(id),
    id_commune    INTEGER NOT NULL REFERENCES commune(id),
    date_demande  DATE NOT NULL DEFAULT CURRENT_DATE,
    montant       NUMERIC(12,2) NOT NULL CHECK (montant >= 0),
    statut        VARCHAR(10) NOT NULL DEFAULT 'EN_ATTENTE'
                  CHECK (statut IN ('EN_ATTENTE', 'DELIVRE'))
);

-- Personnes concernées par la demande, avec leur rôle (pb 3).
CREATE TABLE demande_acte_concerne (
    id               SERIAL PRIMARY KEY,
    id_demande_acte  INTEGER NOT NULL REFERENCES demande_acte(id),
    id_personne      INTEGER NOT NULL REFERENCES personne(id),
    id_role          INTEGER NOT NULL REFERENCES role(id),
    UNIQUE (id_demande_acte, id_personne)
);

-- Valeurs des informations de l'acte pour une demande.
-- Que id_acte_info appartienne bien à l'acte de la demande est vérifié
-- par l'application (pb 5, incohérence 1).
CREATE TABLE acte_info_valeur (
    id               SERIAL PRIMARY KEY,
    id_demande_acte  INTEGER NOT NULL REFERENCES demande_acte(id),
    id_acte_info     INTEGER NOT NULL REFERENCES acte_info(id),
    valeur           TEXT NOT NULL,
    UNIQUE (id_demande_acte, id_acte_info)
);

-- ---------------------------------------------------------------------
--  Index pour les recherches fréquentes (fiche personne, dashboards)
-- ---------------------------------------------------------------------

CREATE INDEX ix_residence_logement        ON residence(id_logement);
CREATE INDEX ix_mariage_personne1         ON mariage(id_personne1);
CREATE INDEX ix_mariage_personne2         ON mariage(id_personne2);
CREATE INDEX ix_personne_pere             ON personne(id_pere);
CREATE INDEX ix_personne_mere             ON personne(id_mere);
CREATE INDEX ix_demande_commune_date      ON demande_acte(id_commune, date_demande);
CREATE INDEX ix_concerne_personne         ON demande_acte_concerne(id_personne);

COMMIT;
