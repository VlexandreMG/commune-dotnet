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
INSERT INTO Demande_Acte (idActe, idDemandeur, idConcerne, date, montant)
SELECT 1, 1, 3, '2026-12-13', prix FROM Acte WHERE id = 1;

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

### 3. Le mariage concerne deux personnes

`Demande_Acte` n'a qu'un seul `idConcerne`, alors qu'un acte de mariage concerne les deux époux.

**Correction possible :** une table `Demande_Acte_Concerne` (idDemandeActe, idPersonne, role), ou lier l'acte de mariage à la ligne de `Union`.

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
