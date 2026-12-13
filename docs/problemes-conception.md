# Problèmes de conception — test « acte de naissance »

Test effectué sur le schéma de [commune.md](commune.md), recopié tel quel dans SQLite.

## Scénario testé

Un enfant naît le 10/12/2026, et son père demande l'acte de naissance.

1. Création de l'enfant dans `Personne` (`id_pere`, `id_mere`, `id_logement` = logement des parents).
2. Création de la `Demande_Acte` : acte = « Acte de naissance », demandeur = le père, concerné = l'enfant.
3. Remplissage de `Acte_info_valeur` : heure, lieu, sexe, déclarant.

**Résultat : ça fonctionne.** Une requête suffit pour reconstituer le bulletin complet : demandeur, enfant, père, mère, logement, fokontany et commune. Le système `Informations` → `Acte_info` → `Acte_info_valeur` permet à chaque type d'acte d'avoir ses propres champs.

## Problèmes relevés

### 1. Recette du dashboard fausse dès qu'un prix change (grave)

On suppose que `HistoActe` possède `idActe` : chaque changement de prix y est enregistré, y compris le premier prix.

Le piège : calculer la recette avec `Acte.prix` donne le prix **actuel**, et non le prix en vigueur à la date de la demande.

#### Scénario

`HistoActe` pour l'acte de naissance (idActe = 1) :

| id | idActe | prix | date       |
|----|--------|------|------------|
| 1  | 1      | 1500 | 2024-01-01 |
| 2  | 1      | 2000 | 2026-01-01 |

Le prix actuel est donc `Acte.prix = 2000`.

Deux demandes ont été faites :

| id | idActe | date       | prix réellement payé |
|----|--------|------------|----------------------|
| 1  | 1      | 2025-06-10 | 1500                 |
| 2  | 1      | 2026-12-13 | 2000                 |

Recette attendue : **3500**.

#### A. Avec `Acte.prix` (faux)

```sql
SELECT SUM(a.prix)
FROM Demande_Acte d
JOIN Acte a ON a.id = d.idActe;
```

Ce calcul donne **4000**. La demande de 2025 est comptée au nouveau prix.

#### B. Avec `HistoActe` (juste, sans nouvelle colonne)

Pour chaque demande, on prend le dernier prix dont la date est inférieure ou égale à la date de la demande :

```sql
SELECT SUM((SELECT h.prix
            FROM HistoActe h
            WHERE h.idActe = d.idActe AND h.date <= d.date
            ORDER BY h.date DESC
            LIMIT 1))
FROM Demande_Acte d;
```

Ce calcul donne **3500**. Il est juste, mais ajoute une sous-requête par demande. Il est aussi fragile si `HistoActe` est incomplet (premier prix absent) ou corrigé après coup.

#### C. Avec une colonne `montant` dans `Demande_Acte` (recommandé)

`montant` est le **prix payé, recopié au moment où la demande est enregistrée**. Ce n'est pas une donnée nouvelle : c'est une copie figée du prix en vigueur ce jour-là, donc la valeur de `Acte.prix`, ou de façon équivalente la ligne de `HistoActe` valable à cette date.

```sql
-- à l'enregistrement de la demande
INSERT INTO Demande_Acte (idActe, idDemandeur, date, montant)
SELECT 1, 1, '2026-12-13', prix FROM Acte WHERE id = 1;

-- dashboard
SELECT SUM(montant) FROM Demande_Acte;
```

Ce calcul donne **3500**, avec une requête simple.

`montant` permet aussi d'enregistrer un montant différent du tarif officiel : une gratuité (indigent) ou une réduction.

**Conclusion :** si `HistoActe.idActe` existe, la solution B est juste. La colonne `montant` (solution C) reste recommandée pour un dashboard simple et fiable.

### 2. L'historique n'est pas conservé (grave)

L'exigence « garder tout l'historique » n'est pas respectée :

- `Personne.id_logement` : un déménagement écrase l'ancien logement, donc on perd aussi la date de départ de la commune.
- `Personne.id_partenaire` : un divorce ou un remariage écrase l'ancien conjoint.

**Correction :**

- `Residence` (id, idPersonne, idLogement, date_debut, date_fin)
- `Mariage` (id, idPersonne1, idPersonne2, date_mariage, date_fin, motif_fin, id_demandeur_divorce)

La table s'appelle `Mariage` et non `Union`, car `UNION` est un mot réservé en SQL.

#### `Residence` : une ligne par personne et par période dans un logement

Une résidence ne concerne pas une personne qui vit seule. Chaque personne a ses propres lignes, et plusieurs personnes peuvent partager le même logement en même temps. `date_fin = NULL` signifie que la personne habite encore ce logement.

Exemple : une famille de 3 personnes au logement 1, puis le père déménage au logement 2.

| id | idPersonne    | idLogement | date_debut | date_fin   |
|----|---------------|------------|------------|------------|
| 1  | 1 (père)      | 1          | 2015-05-01 | 2026-11-30 |
| 2  | 2 (mère)      | 1          | 2015-05-01 | NULL       |
| 3  | 3 (enfant)    | 1          | 2026-12-10 | NULL       |
| 4  | 1 (père)      | 2          | 2026-12-01 | NULL       |

- **Habitants actuels du logement 1 :** `WHERE idLogement = 1 AND date_fin IS NULL`, soit la mère et l'enfant.
- **Historique du père :** il a habité le logement 1 de 2015 à 2026, puis le logement 2.
- **Départ de la commune :** on renseigne `date_fin` sur la dernière ligne, sans en créer de nouvelle.

#### `Mariage` : une ligne par mariage

- `date_fin = NULL` : le couple est toujours marié.
- La fin d'un mariage renseigne `date_fin` et `motif_fin`, qui vaut `divorce` ou `décès`. Le veuvage est donc enregistré explicitement.
- Un remariage crée une nouvelle ligne : l'ancien mariage reste dans l'historique.

| id | idPersonne1 | idPersonne2 | date_mariage | date_fin | motif_fin | id_demandeur_divorce |
|----|-------------|-------------|--------------|----------|-----------|----------------------|
| 1  | 1           | 2           | 2014-08-20   | NULL     | NULL      | NULL                 |

Conjoint actuel d'une personne : `WHERE (idPersonne1 = X OR idPersonne2 = X) AND date_fin IS NULL`.

#### Savoir qui a demandé le divorce

On pourrait penser à utiliser `Demande_Acte.idDemandeur` de l'acte de divorce, mais ce n'est **pas fiable** : le demandeur d'un acte n'est pas forcément le concerné. Un parent ou un avocat peut venir chercher l'acte, et le même acte peut être redemandé plusieurs fois.

**Décision :** colonne `id_demandeur_divorce` dans `Mariage`, nullable :

- l'id de l'époux qui a demandé le divorce ;
- `NULL` si le couple est encore marié, si le mariage a pris fin par décès, ou si le divorce est par consentement mutuel.

Pour savoir si un couple est encore marié, on teste `date_fin IS NULL`, jamais `id_demandeur_divorce`.

Exemple : Rabe Andry (H) et Rasoa Fara (F) se marient en 2019, puis Fara demande le divorce en 2026. Son frère vient ensuite chercher une copie de l'acte. Un autre couple, Koto et Lala, est séparé par le décès de Koto.

| id | idPersonne1 | idPersonne2 | date_mariage | date_fin   | motif_fin | id_demandeur_divorce |
|----|-------------|-------------|--------------|------------|-----------|----------------------|
| 2  | Andry       | Fara        | 2019-04-13   | 2026-10-02 | divorce   | Fara                 |
| 3  | Koto        | Lala        | 2001-02-10   | 2025-07-19 | décès     | NULL                 |

`Demande_Acte` (acte de divorce) : `idDemandeur` = le frère de Fara. Les concernés, dans `Demande_Acte_Concerne` (voir problème 3), sont Andry (Époux) et Fara (Épouse). Le demandeur de l'acte n'est donc pas celle qui a demandé le divorce.

Qui a demandé le divorce, homme ou femme ? (nécessite la colonne `sexe` de `Personne`, voir problème 6)

```sql
SELECT p.nom, p.sexe
FROM Mariage m
JOIN Personne p ON p.id = m.id_demandeur_divorce
WHERE m.id = 2;
```

Résultat : Rasoa Fara, F.

#### Contraintes de cohérence

```sql
-- syntaxe Oracle, comme dans db/01_schema.sql
CHECK (motif_fin IS NULL OR motif_fin IN ('divorce', 'décès')),
-- date_fin et motif_fin : les deux ensemble, ou aucun
CHECK ((date_fin IS NULL AND motif_fin IS NULL)
       OR (date_fin IS NOT NULL AND motif_fin IS NOT NULL)),
CHECK (id_demandeur_divorce IS NULL
       OR (motif_fin IS NOT NULL AND motif_fin = 'divorce'
           AND id_demandeur_divorce IN (id_personne1, id_personne2)))
```

Attention : sans `motif_fin IS NOT NULL`, un mariage en cours (`motif_fin` NULL) avec un `id_demandeur_divorce` serait **accepté**. La comparaison `motif_fin = 'divorce'` donne NULL, et un `CHECK` qui vaut NULL laisse passer la ligne. Avec `motif_fin IS NOT NULL` en premier, le test vaut FALSE, et la ligne est refusée. Ce cas a été trouvé en testant le script SQL ([db/01_schema.sql](../db/01_schema.sql)).

### 3. Le mariage concerne deux personnes

`Demande_Acte` n'a qu'un seul `idConcerne`, alors qu'un acte de mariage concerne les deux époux.

Deux corrections ont été étudiées :

- **A.** Une table `Demande_Acte_Concerne`, avec une ligne par personne concernée.
- **B.** Une colonne `idMariage` dans `Demande_Acte`, qui pointe vers la ligne de `Mariage`.

**Décision : correction A**, avec une table `Role` pour la liste des rôles.

Raisons :

- elle fonctionne pour tous les actes, quel que soit le nombre de personnes concernées ;
- l'historique des actes d'une personne (fiche personne) s'obtient avec une seule requête.

#### Schéma retenu

```sql
Role                  (id, libelle)
Demande_Acte          (id, idActe, idDemandeur, date, montant)   -- idConcerne est supprimé
Demande_Acte_Concerne (id, idDemandeActe, idPersonne, idRole)
```

#### Exemple

La mère de Balou demande l'acte de mariage de Balou et Elia.

`Role`

| id | libelle |
|----|---------|
| 1  | Enfant  |
| 2  | Époux   |
| 3  | Épouse  |
| 4  | Défunt  |

`Demande_Acte`

| id | idActe          | idDemandeur   | date       |
|----|-----------------|---------------|------------|
| 10 | Acte de mariage | Mère de Balou | 2026-12-13 |

`Demande_Acte_Concerne`

| id | idDemandeActe | idPersonne | idRole     |
|----|---------------|------------|------------|
| 1  | 10            | Balou      | 2 (Époux)  |
| 2  | 10            | Elia       | 3 (Épouse) |

Une demande d'acte de naissance n'a qu'une seule ligne dans `Demande_Acte_Concerne` (rôle « Enfant »).

#### Historique des actes d'une personne

```sql
SELECT a.libelle, d.date, r.libelle AS role
FROM Demande_Acte_Concerne c
JOIN Demande_Acte d ON d.id = c.idDemandeActe
JOIN Acte a         ON a.id = d.idActe
JOIN Role r         ON r.id = c.idRole
WHERE c.idPersonne = :idPersonne
ORDER BY d.date;
```

#### Rôles attendus par acte : table `Acte_Role`

**Le problème :** la base ne vérifie pas qu'un acte de mariage a bien un « Époux » et une « Épouse », ni qu'un rôle convient à l'acte demandé.

**Décision : table `Acte_Role`**, plutôt que des contrôles codés en dur dans l'application.

C'est la solution la plus évolutive, car les règles sont des données et non du code. Pour ajouter un nouvel acte, il suffit d'insérer des lignes, sans modifier, recompiler ni redéployer l'application. Elle suit le même principe que `Acte_info` : `Acte_info` décrit les informations d'un acte, `Acte_Role` décrit les personnes concernées.

```sql
Acte_Role (id, idActe, idRole, nombre)
```

| id | idActe                  | idRole | nombre |
|----|-------------------------|--------|--------|
| 1  | Acte de naissance       | Enfant | 1      |
| 2  | Acte de mariage         | Époux  | 1      |
| 3  | Acte de mariage         | Épouse | 1      |
| 4  | Divorce                 | Époux  | 1      |
| 5  | Divorce                 | Épouse | 1      |
| 6  | Acte de décès           | Défunt | 1      |

`Acte_Role` sert à deux choses dans l'application :

1. **Générer le formulaire** de demande : quelles personnes saisir, avec quel rôle. Les champs à remplir viennent déjà de `Acte_info`.
2. **Faire une seule vérification générique**, valable pour tous les actes : pour chaque rôle attendu, `Demande_Acte_Concerne` doit contenir exactement `nombre` personnes, et aucun rôle non prévu.

```sql
-- rôles dont le nombre de personnes ne correspond pas, pour une demande
SELECT ar.idRole, ar.nombre, COUNT(c.id) AS saisis
FROM Demande_Acte d
JOIN Acte_Role ar ON ar.idActe = d.idActe
LEFT JOIN Demande_Acte_Concerne c
       ON c.idDemandeActe = d.id AND c.idRole = ar.idRole
WHERE d.id = :idDemande
GROUP BY ar.idRole, ar.nombre
HAVING COUNT(c.id) <> ar.nombre;
-- résultat vide = demande valide (vérifier aussi qu'aucun idRole saisi n'est absent de Acte_Role)
```

**Ce qui reste dans le code :** les règles qui comparent plusieurs données, par exemple :

- l'Époux et l'Épouse doivent être deux personnes différentes ;
- pour un divorce, le couple doit avoir une ligne dans `Mariage` ;
- un Défunt doit avoir une date de décès.

**Décision :** on garde `nombre`. Pas de `min` / `max` : chaque rôle attendu doit avoir exactement `nombre` personnes.

### 4. Demandeur extérieur à la commune

Le demandeur n'est pas forcément le concerné, et il peut venir d'ailleurs. Si c'est une `Personne`, il faut lui donner un logement, ce qui contredit la règle « toute personne est rattachée à un logement de la commune ».

Solutions étudiées :

- rendre `id_logement` nullable pour les personnes externes ;
- stocker le demandeur externe en texte libre (nom, numéro de CIN) dans `Demande_Acte` ;
- **rattacher la personne externe à un logement d'une autre commune.**

**Décision : rattacher la personne externe à un logement d'une autre commune.**

Les tables `Commune`, `Fokotany` et `Logement` contiennent aussi les autres communes. Une personne externe est une `Personne` normale, avec une `Residence` dans un logement d'un fokontany d'une autre commune. La règle « toute personne est rattachée à un logement » reste donc vraie pour tout le monde.

#### Exemple

Rakoto Hery habite à Toamasina et vient demander à la mairie d'Antananarivo l'acte de naissance de son neveu, né à Antananarivo.

| Commune | id | libelle |
|---|---|---|
| | 1 | Antananarivo Renivohitra |
| | 2 | Toamasina |

| Fokotany | id | libelle | idCommune |
|---|---|---|---|
| | 1 | Analakely | 1 |
| | 2 | Tanambao | 2 |

| Logement | id | libelle | idFokotany |
|---|---|---|---|
| | 1 | Lot II A 45 | 1 |
| | 2 | Lot 12 Tanambao | 2 |

| Residence | idPersonne | idLogement | date_debut | date_fin |
|---|---|---|---|---|
| | Rakoto Hery | 2 | 2026-12-13 | NULL |

Hery peut ensuite être `idDemandeur` dans `Demande_Acte`, comme n'importe quelle personne. La demande est enregistrée avec `idCommune = 1` (Antananarivo), car c'est cette mairie qui délivre l'acte et encaisse l'argent (voir « Plusieurs communes dans le même logiciel » ci-dessous).

#### Avantages

- Pas de cas particulier : un externe est une personne comme les autres.
- **Une arrivée depuis l'extérieur** fonctionne naturellement : on ferme la résidence dans l'autre commune et on en ouvre une dans la nôtre. On garde ainsi l'origine de la personne.
- **Un départ vers une autre commune** fonctionne de la même façon, et on sait où la personne est partie.
- **Un mariage avec une personne d'une autre commune** fonctionne aussi : l'époux externe existe déjà comme `Personne`.

#### Points d'attention

- **Peu d'informations sur les logements externes.** On ne connaît souvent qu'une adresse approximative : le `libelle` suffit, et les coordonnées géographiques sont laissées vides.
- **Risque de doublons :** « Toamasina » saisi deux fois, ou la même personne externe créée deux fois. Il faut chercher l'existant avant de créer.
  **Décision :** on ajoute le numéro de CIN dans `Personne`, avec une contrainte d'unicité. Il est nullable, car un enfant n'a pas de CIN : pour lui, la recherche se fait par nom, date de naissance et parents.

#### Plusieurs communes dans le même logiciel

**Décision :** le logiciel sert **plusieurs communes**, avec un dashboard par commune. Chaque commune a sa mairie : la mairie est l'administration de la commune, pas un niveau au-dessus.

Conséquences sur le schéma :

- **`Demande_Acte.idCommune`** : la commune dont la mairie a délivré l'acte et encaissé l'argent. Le dashboard par commune se base sur cette colonne, **pas sur l'adresse du demandeur**. Dans l'exemple, les 2000 Ar payés par Hery reviennent à Antananarivo, pas à Toamasina.
- **`Utilisateur` (id, nom, login, mot_de_passe, idCommune)** : chaque agent est rattaché à sa commune. Il ne voit et ne gère que les données de sa commune : habitants, demandes, dashboards par fokontany et par logement.
- Pas besoin de colonne pour « marquer » une commune : c'est la commune de l'agent connecté qui sert de filtre.

```sql
-- recette par commune, pour une date
SELECT c.libelle, SUM(d.montant) AS recette
FROM Demande_Acte d
JOIN Commune c ON c.id = d.idCommune
WHERE d.date = :date
GROUP BY c.libelle;

-- habitants actuels de la commune de l'agent connecté
SELECT p.*
FROM Personne p
JOIN Residence r ON r.idPersonne = p.id AND r.date_fin IS NULL
JOIN Logement l  ON l.id = r.idLogement
JOIN Fokotany f  ON f.id = l.idFokotany
WHERE f.idCommune = :idCommuneAgent;
```

**Décisions :**

- **Même prix pour toutes les communes.** `Acte.prix` et `HistoActe` restent sans `idCommune` : un changement de prix s'applique partout.
- **Les dashboards ont trois niveaux seulement : commune, fokontany, logement.** Pas de district ni de région au-dessus de `Commune`.

### 5. Incohérences acceptées par la base

#### Incohérence 1 : une information qui n'appartient pas à l'acte demandé

Une valeur de `Acte_info_valeur` peut pointer vers un `Acte_info` d'un autre acte que celui de la `Demande_Acte`. Dans le test, « Cause du décès » a été acceptée sur une demande d'acte de naissance.

**Décision : contrôle dans l'application.** Avant d'enregistrer une valeur, l'application vérifie que `Acte_info.idActe` est égal à `Demande_Acte.idActe`. Ce contrôle se fait dans la même vérification générique que les rôles (`Acte_Role`, problème 3) : l'application lit `Acte_info` et `Acte_Role` de l'acte, et refuse tout ce qui n'y figure pas.

```sql
-- valeurs dont l'info n'appartient pas à l'acte de la demande (résultat vide = OK)
SELECT v.id
FROM Acte_info_valeur v
JOIN Demande_Acte d ON d.id = v.idDemandeActe
JOIN Acte_info ai   ON ai.id = v.id_Acte_info
WHERE v.idDemandeActe = :idDemande
  AND ai.idActe <> d.idActe;
```

Comme ce contrôle n'existe pas dans la base, **l'application doit être le seul moyen d'écrire dans la base** :

- un compte de base de données dédié à l'application, dont le mot de passe est stocké dans la configuration du serveur (pas dans le code) ;
- ce compte n'a que les droits nécessaires (`SELECT`, `INSERT`, `UPDATE`) : pas de `DROP`, ni de modification du schéma, ni de `DELETE` sur les tables d'historique ;
- personne d'autre (agents, utilisateurs) n'a d'accès direct à la base. Les agents passent par l'application, avec leur compte `Utilisateur` (problème 4) ;
- la base n'est pas accessible depuis l'extérieur du serveur ;
- les écritures d'une demande (demande, concernés, valeurs) se font dans une **transaction** : tout est enregistré, ou rien.

#### Incohérence 2 : des champs obligatoires laissés vides

Une demande sans demandeur (ou sans acte, sans concerné) est acceptée, car aucune colonne n'est déclarée obligatoire.

**Décision : ajouter `NOT NULL`** sur les colonnes obligatoires, par exemple :

- `Demande_Acte` : `idActe`, `idDemandeur`, `idCommune`, `date`, `montant`
- `Demande_Acte_Concerne` : `idDemandeActe`, `idPersonne`, `idRole`
- `Acte_info_valeur` : `idDemandeActe`, `id_Acte_info`
- `Fokotany.idCommune`, `Logement.idFokotany`, `Personne.nom`
- `Residence` : `idPersonne`, `idLogement`, `date_debut`
- `Mariage` : `idPersonne1`, `idPersonne2`, `date_mariage`

Les `NOT NULL` restent dans la base, même si l'application vérifie aussi : ils ne coûtent rien et protègent contre une erreur de programmation.

### 6. Colonnes manquantes

| Table          | Colonnes à ajouter                                         |
|----------------|------------------------------------------------------------|
| `Personne`     | prénom, sexe, lieu de naissance, date de décès, numéro de CIN (unique, nullable : voir problème 4) |
| `Logement`     | latitude, longitude (coordonnée géographique demandée) — **décidé** |
| `Demande_Acte` | montant (voir problème 1), idCommune (voir problème 4), statut (en attente / délivré) |
| `Utilisateur` (nouvelle) | id, login, mot_de_passe, type (ADMIN / PERSONNE), id_personne (voir problème 8) |

### 7. Orthographe

« Fokotany » → **Fokontany**.

### 8. Comptes de l'application et circuit d'une personne

**Décision : deux types de comptes**, dans la table `utilisateur` :

| Type | Peut faire | Lié à |
|---|---|---|
| `ADMIN` | Dashboard de chaque commune, CRUD complet, validation des demandes | rien (`id_personne` vide) |
| `PERSONNE` | Faire une demande d'acte, obtenir ses actes, voir son historique | sa ligne de `personne` (un seul compte par personne) |

Une personne se connecte avec son **numéro de CIN** : seuls les adultes ont donc un compte. Pour un enfant, ce sont les parents qui demandent.

Ces comptes sont ceux de l'**application**. Ils n'ont rien à voir avec les comptes Oracle : l'application se connecte toujours à la base avec `COMMUNE_APP` (problème 5).

#### Circuit d'une demande

1. **La personne choisit un acte.** Le formulaire est construit à partir de `acte_role` (personnes concernées, avec leur rôle) et de `acte_info` (informations à saisir).
2. **Elle valide.** L'application enregistre en une seule transaction :
   - `demande_acte`, avec :
     - `id_demandeur` = la personne connectée ;
     - `montant` = prix du jour ;
     - `statut` = `EN_ATTENTE` ;
     - `id_commune` = **commune de résidence actuelle de la personne concernée** (automatique) ;
   - les concernés (`demande_acte_concerne`) ;
   - les valeurs (`acte_info_valeur`).
3. **L'admin vérifie la demande.** Il la passe à `REFUSE`, ou il applique les effets de l'acte (naissance : création de l'enfant ; mariage : ligne `mariage` ; changement de résidence : fermeture et ouverture de `residence`...) puis la passe à `DELIVRE`.
4. **La personne télécharge ou imprime l'acte délivré.**

**Décision pour la naissance :** ce sont les parents qui saisissent l'enfant dans la demande. L'admin crée l'enfant dans `personne` au moment de la validation.

#### Historique

**Décision :** un écran « Historique » dans l'espace personne affiche tout ce qui concerne la personne, en une seule liste triée par date. Il lit la vue `v_historique_personne` ([db/01_schema.sql](../db/01_schema.sql)), qui rassemble :

- les demandes qu'elle a faites ;
- les actes qui la concernent, demandés par quelqu'un d'autre ;
- ses arrivées dans un logement et ses départs ;
- ses mariages et leurs fins.

```sql
SELECT * FROM v_historique_personne WHERE id_personne = :moi ORDER BY date_evenement DESC;
```

#### Reporté à plus tard

On commence avec un compte `PERSONNE` simple. Ces points seront traités ensuite :

- **Naissance :**
  - rôles Père et Mère ;
  - informations de l'enfant (nom, prénom, sexe, date et lieu de naissance) dans `acte_info` ;
  - vérification des rôles faite à la validation par l'admin ;
  - commune qui encaisse = celle de la mère.
- **Père inconnu :** `acte_role.nombre` est exact, il faudra autoriser l'absence du Père.
- **Mariage entre deux communes :** laquelle encaisse ?
- **Changement de résidence :** la commune qui encaisse est-elle celle de départ ou celle d'arrivée ?
