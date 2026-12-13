-- =====================================================================
--  Droits du compte de l'application (pb 5) : seule l'application écrit dans la base
--
--  À exécuter connecté en tant que COMMUNE, après 01_schema.sql :
--    sqlplus commune/<mot_de_passe>@<service> @db/02_securite.sql
--
--  À relancer après chaque ajout de table ou de vue.
--
--  Côté .NET, l'application se connecte avec COMMUNE_APP. Les tables appartiennent
--  à COMMUNE : utiliser le schéma par défaut "COMMUNE" (EF Core : HasDefaultSchema),
--  ou "ALTER SESSION SET CURRENT_SCHEMA = commune" à la connexion.
--  Le mot de passe va dans la configuration du serveur (variable d'environnement,
--  secrets .NET), jamais dans un appsettings.json versionné.
-- =====================================================================

WHENEVER SQLERROR EXIT FAILURE

-- Lire, ajouter, modifier. Pas de DELETE : l'historique est conservé.
-- Pas de DROP / ALTER : COMMUNE_APP ne possède pas les tables.
BEGIN
    FOR t IN (SELECT table_name FROM user_tables) LOOP
        EXECUTE IMMEDIATE 'GRANT SELECT, INSERT, UPDATE ON ' || t.table_name || ' TO commune_app';
    END LOOP;
    FOR v IN (SELECT view_name FROM user_views) LOOP
        EXECUTE IMMEDIATE 'GRANT SELECT ON ' || v.view_name || ' TO commune_app';
    END LOOP;
END;
/

-- Les anciens prix ne se modifient pas : un changement de prix ajoute une ligne.
REVOKE UPDATE ON histo_acte FROM commune_app;

-- Rappel : n'ouvrir le listener Oracle (port 1521) qu'au serveur de l'application.
