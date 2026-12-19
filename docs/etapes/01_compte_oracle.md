# Étape 1 : le compte Oracle `commune` et le socle APJ

Ce document explique comment créer le compte Oracle de la commune, y installer les tables dont APJ a besoin, puis vérifier que la connexion marche.

| Sous-étape | Script | Exécuté en | État |
|---|---|---|---|
| 1. Créer le compte `commune` | [db/socle/00_compte_oracle.sql](../../db/socle/00_compte_oracle.sql) | administrateur (`sysdba`) | ✅ fait le 19/12/2026 |
| 2. Installer le socle APJ | [db/socle/01_socle_apj.sql](../../db/socle/01_socle_apj.sql) | `commune` | ✅ fait le 19/12/2026 |
| 3. Vérifier la connexion APJ | programme Java jetable | — | ✅ `commune` / `commune` se connecte |

**La base :** Oracle Database 11g Enterprise Edition 11.2.0.1, dans le conteneur Docker `oracle`, SID `EE`, port 1521.

---

## 0. Ouvrir `sqlplus` dans le conteneur

Il faut lancer `sqlplus` sous l'utilisateur Linux `oracle`, en lui donnant le chemin d'Oracle :

```bash
docker exec -it -u oracle oracle bash -c 'export ORACLE_HOME=/u01/app/oracle/product/11.2.0/EE ORACLE_SID=EE PATH=/u01/app/oracle/product/11.2.0/EE/bin:$PATH; sqlplus / as sysdba'
```

| Morceau | Rôle |
|---|---|
| `docker exec -it` | lance une commande dans le conteneur, en mode interactif |
| `-u oracle` | sous l'utilisateur Linux `oracle`, qui est dans le groupe `dba` |
| `oracle` (le 2e) | le nom du conteneur |
| `ORACLE_HOME`, `ORACLE_SID`, `PATH` | indiquent où est installé Oracle et quelle base utiliser |
| `sqlplus / as sysdba` | se connecte en administrateur, sans mot de passe (grâce au groupe `dba`) |

Deux erreurs à connaître :
- en `root` (sans `-u oracle`) : `ORA-01031: insufficient privileges`, car `root` n'est pas administrateur Oracle ;
- en `oracle` sans les `export` : `sqlplus: command not found`, car le chemin n'est pas défini.

Pour se connecter **en tant que `commune`**, on remplace `/ as sysdba` par `commune/commune`.

### Lancer un script `.sql` du projet

Le conteneur ne voit pas les fichiers du PC. Il faut d'abord y copier le script avec `docker cp`, puis le lancer avec `@` :

```bash
docker cp db/socle/00_compte_oracle.sql oracle:/tmp/
# puis, dans sqlplus :
@/tmp/00_compte_oracle.sql commune
```

---

## 1. Créer le compte `commune`

Script : [db/socle/00_compte_oracle.sql](../../db/socle/00_compte_oracle.sql), à lancer **en `sysdba`**. Le mot de passe est passé en paramètre, après le nom du script (`&1` dans le fichier), pour ne pas être écrit dans le dépôt.

```sql
CREATE USER commune IDENTIFIED BY "&1"
  DEFAULT TABLESPACE USERS
  TEMPORARY TABLESPACE TEMP
  QUOTA UNLIMITED ON USERS;

GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE PROCEDURE, CREATE TRIGGER, CREATE SYNONYM, CREATE TYPE
  TO commune;

GRANT SELECT ON ARBIOCHEMSTANDARD.UTILISATEUR TO commune;
-- … une ligne par table du socle (13 en tout)
```

| Ligne | Ce qu'elle fait |
|---|---|
| `CREATE USER commune IDENTIFIED BY "&1"` | crée le compte `commune`. Son mot de passe est le 1er paramètre du script |
| `DEFAULT TABLESPACE USERS` | indique où ses tables seront stockées |
| `TEMPORARY TABLESPACE TEMP` | indique l'espace utilisé pour les tris et les calculs temporaires |
| `QUOTA UNLIMITED ON USERS` | l'autorise à remplir cet espace. Sans cette ligne, la création de tables échoue |
| `GRANT CREATE SESSION` | l'autorise à se connecter |
| `GRANT CREATE TABLE, VIEW, …` | l'autorise à créer les objets dont le socle et le métier ont besoin |
| `GRANT SELECT ON ARBIOCHEMSTANDARD.xxx` | l'autorise à **lire** les 13 tables du socle, pour les recopier à la sous-étape 2 |

### Différence avec `cinema`

Le compte `cinema` a reçu le rôle **`DBA`**, qui donne tous les droits sur toute la base (202 privilèges). Le compte `commune` n'a que ce dont il a besoin : créer ses propres objets et lire les 13 tables à recopier. Un compte qui a moins de droits fait moins de dégâts en cas d'erreur ou de mot de passe volé.

### Vérifier

```sql
SELECT username, account_status FROM dba_users WHERE username = 'COMMUNE';
-- COMMUNE   OPEN
```

Oracle range les noms en **majuscules** : on écrit `commune`, il stocke `COMMUNE`.

### Supprimer le compte, pour tout recommencer

```sql
DROP USER commune CASCADE;   -- CASCADE : supprime aussi toutes ses tables
```

---

## 2. Installer le socle APJ

Script : [db/socle/01_socle_apj.sql](../../db/socle/01_socle_apj.sql), à lancer **connecté en `commune`**. Il est repris de `cinema/database/00_socle.sql`.

APJ a besoin de ses propres tables pour la connexion, le menu et l'historique. Le script les recopie depuis le compte `ARBIOCHEMSTANDARD` de la même base :

| Copiées avec leurs données | Copiées vides | Vues recréées |
|---|---|---|
| `UTILISATEUR`, `PARAMCRYPT`, `ROLES`, `DIRECTION`, `CNAPS_USER`, `CONFIGURATION`, `MASOCIETE` | `ANNULATIONUTILISATEUR`, `ACTIONROLE`, `HISTORIQUE`, `MENUDYNAMIQUE`, `USERMENU`, `USERHOMEPAGE` | `LISTECOLONNETABLE`, `UTILISATEURVALIDE`, `UTILISATEURVUE` |

Il crée aussi la séquence `SEQHISTORIQUE` et sa fonction `GETSEQHISTORIQUE`, puis le compte applicatif `commune`.

> **`LISTECOLONNETABLE` est indispensable.** APJ y lit la liste des colonnes de chaque table pour construire ses requêtes. Sans elle, aucune recherche ne marche (`ORA-00942`).

### Le compte applicatif : un mot de passe chiffré

Le compte qui se connecte à l'application (`commune` / `commune`) est une ligne de la table `UTILISATEUR`. Ce n'est pas le compte Oracle, même s'ils portent le même nom. Son mot de passe est stocké **chiffré** par APJ :

```sql
INSERT INTO UTILISATEUR (refuser, loginuser, pwduser, nomuser, adruser, teluser, idrole)
VALUES (990001, 'commune', '8kiiqja', 'Gestionnaire commune', 'DIR42', NULL, 'dsi');
INSERT INTO PARAMCRYPT (id, niveau, croissante, idutilisateur)
VALUES ('CRYCOMMUNE1', 4, 1, '990001');
```

`8kiiqja` est le résultat de `utilitaire.Utilitaire.cryptWord("commune", 4, 1)`, la fonction d'APJ. Les paramètres 4 et 1 sont le niveau et la croissante enregistrés dans `PARAMCRYPT`. Pour créer un autre compte, on calcule son mot de passe avec un petit programme Java qui utilise les jars du projet :

```java
public class Crypt {
    public static void main(String[] a) throws Exception {
        System.out.println(utilitaire.Utilitaire.cryptWord("commune", 4, 1));   // 8kiiqja
    }
}
```

```bash
CP="build-file/lib/*"; J=/usr/lib/jvm/java-8-openjdk-amd64/bin
$J/javac -cp "$CP" Crypt.java && $J/java -cp "$CP:." Crypt
```

Pour vérifier la méthode, le même calcul redonne bien `8ejai6` pour `cinema`, la valeur notée dans le cinéma.

### Vérifier

```sql
SELECT object_type, COUNT(*) FROM user_objects GROUP BY object_type;
-- TABLE 13 | VIEW 3 | SEQUENCE 1 | FUNCTION 1 | INDEX 3

SELECT loginuser, idrole FROM utilisateurvalide WHERE loginuser = 'commune';
-- commune  dsi
```

---

## 3. Vérifier la connexion APJ

Le fichier `commune-ejb/src/java/apj.properties` (non versionné, voir `apj.properties.exemple`) dit à APJ où se connecter :

```properties
apj.connection.url=jdbc:oracle:thin:@127.0.0.1:1521:EE
apj.connection.user=commune
apj.connection.password=commune
```

Test sans WildFly, avec un programme jetable qui appelle la même méthode que la page de connexion (`testLogin.jsp`) :

```java
user.UserEJBBean u = new user.UserEJBBean();
u.testLogin("commune", "commune", null, null);
```

```bash
ant compile
CP="build-file/commune_jar:build-file/lib/*"
```

Résultat :

```
OK login: commune role=dsi accueil=accueil.jsp
```

La connexion marche. Il n'y a encore aucune ligne dans `USERHOMEPAGE`, donc l'utilisateur arrive sur `accueil.jsp`, la page par défaut.

---

## Ordre complet, sur une base vide

```bash
cd /home/balou/S5/MrTahina/commune-java
docker cp db/socle/00_compte_oracle.sql oracle:/tmp/
docker cp db/socle/01_socle_apj.sql     oracle:/tmp/
# 1. en sysdba       : @/tmp/00_compte_oracle.sql commune
# 2. en commune      : @/tmp/01_socle_apj.sql
# 3. le projet       : ant, puis démarrer WildFly → http://localhost:8080/commune
```

## Ce qui reste à faire

- **Les tables métier** ([db/01_schema.sql](../../db/01_schema.sql)) ne sont pas encore installées. Elles utilisent `GENERATED BY DEFAULT AS IDENTITY`, qui **n'existe pas en Oracle 11g** : il faut les passer en séquences, ce qui correspond aussi aux id d'APJ.
- **Le compte `COMMUNE_APP`** prévu dans [db/00_utilisateurs.sql](../../db/00_utilisateurs.sql) n'est pas créé. Pour l'instant, l'application se connecte directement en `commune`.
