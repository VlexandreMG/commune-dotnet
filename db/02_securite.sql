-- =====================================================================
--  Sécurité : seule l'application écrit dans la base (pb 5)
--
--  À exécuter par un administrateur, en passant le mot de passe en variable
--  (il ne doit jamais être écrit dans ce fichier ni dans le code) :
--
--    psql -d commune -v app_password='...' -f db/02_securite.sql
--
--  Le mot de passe est ensuite stocké dans la configuration du serveur
--  (variable d'environnement ou secrets .NET), pas dans appsettings.json versionné.
-- =====================================================================

-- Compte utilisé par l'application, et par elle seule.
CREATE ROLE commune_app LOGIN PASSWORD :'app_password';

-- Personne d'autre ne peut créer d'objets dans le schéma.
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;

GRANT CONNECT ON DATABASE commune TO commune_app;
GRANT USAGE ON SCHEMA public TO commune_app;

-- Lire, ajouter, modifier. Pas de DELETE : l'historique est conservé.
-- Pas de DROP / ALTER : l'application ne peut pas modifier la structure.
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA public TO commune_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO commune_app;

-- Les tables d'historique ne se modifient pas après coup, sauf pour fermer une période.
REVOKE UPDATE ON histo_acte FROM commune_app;

-- Rappel : dans pg_hba.conf / postgresql.conf, n'autoriser les connexions
-- que depuis le serveur de l'application (listen_addresses, règles hôte).
