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
- `Union` (id, idPersonne1, idPersonne2, date_mariage, date_divorce)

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

#### `Union` : une ligne par mariage

`date_divorce = NULL` signifie que le couple est toujours marié. Un divorce renseigne `date_divorce`, et un remariage crée une nouvelle ligne : l'ancien mariage reste dans l'historique.

| id | idPersonne1 | idPersonne2 | date_mariage | date_divorce |
|----|-------------|-------------|--------------|--------------|
| 1  | 1           | 2           | 2014-08-20   | NULL         |

Conjoint actuel d'une personne : `WHERE (idPersonne1 = X OR idPersonne2 = X) AND date_divorce IS NULL`.

#### Savoir qui a demandé le divorce

`Union` ne dit pas qui est à l'origine du divorce, et `Personne` n'a pas de colonne `sexe` (voir problème 6).

On pourrait penser à utiliser `Demande_Acte.idDemandeur` de l'acte de divorce, mais ce n'est **pas fiable** : le demandeur d'un acte n'est pas forcément le concerné. Un parent ou un avocat peut venir chercher l'acte, et le même acte peut être redemandé plusieurs fois.

**Correction :** ajouter dans `Union` une colonne `id_demandeur_divorce`, nullable :

- l'id de l'époux qui a demandé le divorce ;
- `NULL` si le couple est encore marié, ou si le divorce est par consentement mutuel (dans ce cas, préciser avec `motif_fin`).

Exemple : Rabe Andry (H) et Rasoa Fara (F) se marient en 2019, puis Fara demande le divorce en 2026. Son frère vient ensuite chercher une copie de l'acte.

| id | idPersonne1 | idPersonne2 | date_mariage | date_divorce | id_demandeur_divorce | motif_fin |
|----|-------------|-------------|--------------|--------------|----------------------|-----------|
| 2  | Andry       | Fara        | 2019-04-13   | 2026-10-02   | Fara                 | divorce   |

`Demande_Acte` (acte de divorce) : `idDemandeur` = le frère de Fara. Les concernés, dans `Demande_Acte_Concerne` (voir problème 3), sont Andry (Époux) et Fara (Épouse). Le demandeur de l'acte n'est donc pas celle qui a demandé le divorce.

Qui a demandé le divorce, homme ou femme ?

```sql
SELECT p.nom, p.sexe
FROM `Union` u
JOIN Personne p ON p.id = u.id_demandeur_divorce
WHERE u.id = 2;
```

Résultat : Rasoa Fara, F.

Remarque : un veuvage met aussi fin à l'union. On peut le déduire de la date de décès de la personne, ou renommer la colonne en `date_fin` avec un `motif_fin` (divorce / décès).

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

#### Point d'attention

La base ne vérifie pas qu'un acte de mariage a bien un « Époux » et une « Épouse », ni qu'un rôle convient à l'acte demandé. Deux possibilités :

- faire ce contrôle dans l'application ;
- ajouter une table `Acte_Role` (idActe, idRole, nombre), sur le même principe que `Acte_info`, pour lister les rôles attendus par chaque acte.

### 4. Demandeur extérieur à la commune

Le demandeur n'est pas forcément le concerné, et il peut venir d'ailleurs. Si c'est une `Personne`, il faut lui donner un logement, ce qui contredit la règle « toute personne est rattachée à un logement de la commune ».

**Deux solutions :**

- rendre `id_logement` nullable pour les personnes externes ;
- ou stocker le demandeur externe en texte libre (nom, numéro de CIN) dans `Demande_Acte`.

### 5. Incohérences acceptées par la base

- **Info d'un autre acte :** une valeur de `Acte_info_valeur` peut pointer vers un `Acte_info` d'un autre acte. Dans le test, « Cause du décès » a été acceptée sur une demande d'acte de naissance.
  **Correction :** contrôle côté application, ou `idActe` dans `Acte_info_valeur` avec une clé étrangère composite.
- **Champs vides :** une demande sans demandeur (ou sans acte, sans concerné) est acceptée.
  **Correction :** ajouter des `NOT NULL`.

### 6. Colonnes manquantes

| Table          | Colonnes à ajouter                                         |
|----------------|------------------------------------------------------------|
| `Personne`     | prénom, sexe, lieu de naissance, date de décès             |
| `Logement`     | latitude, longitude (coordonnée géographique demandée)     |
| `Demande_Acte` | montant (voir problème 1), statut (en attente / délivré)   |

### 7. Orthographe

« Fokotany » → **Fokontany**.
