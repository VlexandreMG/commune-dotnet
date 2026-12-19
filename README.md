# Commune

Gestion d'une commune, construite sur le framework **APJ** à partir du socle vide de `cinema`.

- Serveur : WildFly 10.1, adresse prévue `http://localhost:8080/commune`
- Base : Oracle (conteneur Docker `oracle`), utilisateur `commune`
- Construction et déploiement : `ant`, depuis ce dossier
- Affichage : Angular (à venir). Les pages JSP du socle (connexion, menu) servent pour l'instant à vérifier que tout marche.

## Installer

```bash
# 1. Les jars (non versionnés) : recopiés depuis cinema
cp /home/balou/S5/MrTahina/cinema/build-file/lib/*.jar build-file/lib/

# 2. La connexion à la base (non versionnée)
cp commune-ejb/src/java/apj.properties.exemple commune-ejb/src/java/apj.properties
#    puis y mettre le mot de passe du compte Oracle

# 3. La base
#    db/socle/00_compte_oracle.sql  (en sysdba : crée le compte, voir docs/etapes/01_compte_oracle.md)
#    db/socle/01_socle_apj.sql      (connexion, menu, historique d'APJ)
#    puis les scripts métier de db/
```

## Lancer

```bash
JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64 ant compile   # vérifier que ça compile
JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64 ant           # compiler + déployer dans WildFly
cd /home/balou/S5/MrTahina/akoho.zip/wildfly-10.1.0.Final
JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64 ./bin/standalone.sh
```

Ouvrir http://localhost:8080/commune, compte **`commune` / `commune`**.

## Structure

```
commune-java/
├── build.xml              construction + déploiement
├── build-file/lib/        bibliothèques (.jar), dont apj-core.jar et apj-core2.jar
├── commune-ejb/           couche métier (Java)
│   └── src/
│       ├── conf/          MANIFEST.MF, jboss.xml
│       └── java/          apj.properties, user/, societe/, utils/, resources/, puis les modules métier
├── commune-war/           couche web
│   ├── src/java/servlet/  servlets du projet (la future API pour Angular)
│   └── web/               index.jsp, WEB-INF/, pages/ du socle, CSS, JS, images
├── db/                    scripts SQL (socle/ = tables d'APJ)
└── docs/                  conception de la commune, etapes/ (une doc par étape), cinema/ (docs du cinéma, en référence)
```
