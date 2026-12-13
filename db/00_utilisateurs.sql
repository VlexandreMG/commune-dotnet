-- =====================================================================
--  Comptes Oracle : à exécuter par un DBA (SYSTEM), dans la PDB visée
--
--    sqlplus system/<mot_de_passe>@<service> @db/00_utilisateurs.sql <mdp_commune> <mdp_app>
--
--  Les deux mots de passe sont passés en paramètres (&1 et &2) :
--  ils ne doivent jamais être écrits dans ce fichier ni dans le code.
--
--  COMMUNE      : propriétaire des tables. Sert à installer le schéma, pas à l'application.
--  COMMUNE_APP  : compte utilisé par l'application, et par elle seule (pb 5).
--                 Il ne possède rien : il reçoit seulement des droits sur les tables
--                 de COMMUNE (voir 02_securite.sql).
--
--  Adapter le tablespace (USERS) si besoin.
-- =====================================================================

WHENEVER SQLERROR EXIT FAILURE

CREATE USER commune IDENTIFIED BY "&1"
    DEFAULT TABLESPACE users
    QUOTA UNLIMITED ON users;

GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE, CREATE PROCEDURE TO commune;

CREATE USER commune_app IDENTIFIED BY "&2";

-- Seulement le droit de se connecter : ni création de table, ni DROP, ni ALTER.
GRANT CREATE SESSION TO commune_app;

EXIT
