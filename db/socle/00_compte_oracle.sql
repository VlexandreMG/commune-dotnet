-- ============================================================
-- Commune : le compte Oracle COMMUNE (base locale de développement)
-- A executer en administrateur (sqlplus / as sysdba), AVANT 01_socle_apj.sql.
-- Le mot de passe est passe en parametre (&1) : il n'est pas ecrit ici.
--
--   @db/socle/00_compte_oracle.sql commune
--
-- Voir docs/etapes/01_compte_oracle.md.
-- ============================================================

WHENEVER SQLERROR EXIT FAILURE

CREATE USER commune IDENTIFIED BY "&1"
  DEFAULT TABLESPACE USERS
  TEMPORARY TABLESPACE TEMP
  QUOTA UNLIMITED ON USERS;

GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE PROCEDURE, CREATE TRIGGER, CREATE SYNONYM, CREATE TYPE
  TO commune;

-- Lire les tables du socle a recopier (01_socle_apj.sql), et seulement elles.
-- (cinema avait le role DBA a la place : commune n'en a pas besoin.)
GRANT SELECT ON ARBIOCHEMSTANDARD.UTILISATEUR           TO commune;
GRANT SELECT ON ARBIOCHEMSTANDARD.PARAMCRYPT            TO commune;
GRANT SELECT ON ARBIOCHEMSTANDARD.ROLES                 TO commune;
GRANT SELECT ON ARBIOCHEMSTANDARD.DIRECTION             TO commune;
GRANT SELECT ON ARBIOCHEMSTANDARD.CNAPS_USER            TO commune;
GRANT SELECT ON ARBIOCHEMSTANDARD.CONFIGURATION         TO commune;
GRANT SELECT ON ARBIOCHEMSTANDARD.MASOCIETE             TO commune;
GRANT SELECT ON ARBIOCHEMSTANDARD.ANNULATIONUTILISATEUR TO commune;
GRANT SELECT ON ARBIOCHEMSTANDARD.ACTIONROLE            TO commune;
GRANT SELECT ON ARBIOCHEMSTANDARD.HISTORIQUE            TO commune;
GRANT SELECT ON ARBIOCHEMSTANDARD.MENUDYNAMIQUE         TO commune;
GRANT SELECT ON ARBIOCHEMSTANDARD.USERMENU              TO commune;
GRANT SELECT ON ARBIOCHEMSTANDARD.USERHOMEPAGE          TO commune;
