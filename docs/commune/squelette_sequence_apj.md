# Squelette : créer une séquence pour APJ

Un modèle à recopier pour chaque nouvelle table. La leçon complète, avec les cas difficiles, est dans [creer_une_sequence.md](../cinema/apprentissageAPJ/creer_une_sequence.md).

---

## 1. L'idée en une phrase

APJ veut des id **texte**, comme `COM000001`. Pour les fabriquer, il demande un **numéro** à Oracle, puis il ajoute un **préfixe** devant.

```
APJ  ──« select GETSEQCOMMUNE from dual »──►  fonction GETSEQCOMMUNE
                                                 └─► lit SEQ_COMMUNE.NEXTVAL → 1
APJ  ◄──────────────── 1 ─────────────────────
APJ  : "COM" + "000001"  =  COM000001
```

| Objet | Où | Rôle | Analogie |
|---|---|---|---|
| la **séquence** `SEQ_COMMUNE` | Oracle | le compteur : 1, 2, 3… sans jamais donner deux fois le même | le **distributeur de tickets** |
| la **fonction** `GETSEQCOMMUNE` | Oracle | prend le ticket suivant et le renvoie | le **guichetier** |
| le **préfixe** `COM` | Java | les lettres devant le numéro | la **lettre du guichet** |

**Pourquoi une fonction ?** APJ exécute toujours `select <nom> from dual`. Une séquence ne se lit pas comme ça (il faut écrire `SEQ_COMMUNE.NEXTVAL`), alors que la fonction, si. Elle sert d'intermédiaire.

---

## 2. Le squelette à remplir

Remplace **`MATABLE`** par le nom de ta table et **`XXX`** par son préfixe de 3 lettres.

### Côté Oracle (dans le script de la table, connecté en `commune`)

```sql
-- 1. La table : id en texte
CREATE TABLE MATABLE (
    id  VARCHAR2(100) PRIMARY KEY,
    -- ... les autres colonnes
);

-- 2. Le compteur (TOUJOURS avant la fonction)
CREATE SEQUENCE SEQ_MATABLE;

-- 3. La fonction appelée par APJ
CREATE OR REPLACE FUNCTION GETSEQMATABLE RETURN NUMBER IS r NUMBER;
BEGIN SELECT SEQ_MATABLE.NEXTVAL INTO r FROM DUAL; RETURN r; END;
/
```

### Côté Java (dans la classe de la table)

```java
@Override
public void construirePK(Connection c) throws Exception {
    this.preparePk("XXX", "GETSEQMATABLE");   // préfixe + NOM DE LA FONCTION
    this.setId(makePK(c));
}
```

### Pour insérer des données de test à la main

```sql
INSERT INTO MATABLE (id, ...) VALUES ('XXX' || LPAD(GETSEQMATABLE, 6, '0'), ...);
```

Il ne faut **jamais** écrire l'id en dur (`'XXX000001'`) : sinon la séquence n'avance pas, et APJ redonnera plus tard le même id (`ORA-00001`, clé en double).

---

## 3. La fonction, mot à mot

```sql
CREATE OR REPLACE FUNCTION GETSEQCOMMUNE RETURN NUMBER IS r NUMBER;
BEGIN SELECT SEQ_COMMUNE.NEXTVAL INTO r FROM DUAL; RETURN r; END;
/
```

| Morceau | Sens |
|---|---|
| `CREATE OR REPLACE` | crée la fonction, ou la **remplace** si elle existe déjà. On peut donc relancer le script sans erreur. |
| `FUNCTION GETSEQCOMMUNE` | son nom, celui qu'on donnera à `preparePk` |
| `RETURN NUMBER` | elle **renvoie un nombre** |
| `IS r NUMBER;` | déclare une **variable** `r`, une boîte qui contiendra un nombre |
| `BEGIN` | début des instructions |
| `SELECT SEQ_COMMUNE.NEXTVAL` | prend le **numéro suivant** du compteur |
| `INTO r` | et le range **dans la boîte** `r` |
| `FROM DUAL` | `DUAL` est une table spéciale d'Oracle qui a une seule ligne. On s'en sert quand on veut calculer une valeur sans lire de vraie table. |
| `RETURN r;` | renvoie le contenu de la boîte à celui qui a appelé, ici APJ |
| `END;` | fin des instructions |
| `/` **seul sur sa ligne** | dit à `sqlplus` : « exécute maintenant ». **Sans lui, la fonction n'est pas créée.** |

Le même code, écrit sur plusieurs lignes pour mieux le lire :

```sql
CREATE OR REPLACE FUNCTION GETSEQCOMMUNE
RETURN NUMBER
IS
    r NUMBER;                                   -- la boîte
BEGIN
    SELECT SEQ_COMMUNE.NEXTVAL INTO r FROM DUAL; -- prendre un ticket, le mettre dans la boîte
    RETURN r;                                   -- rendre la boîte
END;
/
```

---

## 4. Les règles de nommage

| Pour la table | Séquence | Fonction | Préfixe |
|---|---|---|---|
| `MATABLE` | `SEQ_MATABLE` | `GETSEQMATABLE` | 3 lettres |
| `COMMUNE` | `SEQ_COMMUNE` | `GETSEQCOMMUNE` | `COM` |

- **Une séquence et une fonction par table.**
- **Un préfixe différent pour chaque table** : en lisant un id, on sait d'où il vient.
- **30 caractères maximum** pour un nom en Oracle 11g. Au-delà : `ORA-00972: identifier is too long`.

### Les préfixes prévus pour la commune

À confirmer au moment de créer chaque table : les noms de table peuvent encore changer.

| Table | Préfixe |
|---|---|
| `COMMUNE` | `COM` |
| `FOKONTANY` | `FKT` |
| `LOGEMENT` | `LOG` |
| `PERSONNE` | `PRS` |
| `RESIDENCE` | `RES` |
| `ACTE` | `ACT` |
| table des rôles d'acte | `ROL` |
| table acte ↔ rôle | `ACR` |
| table des demandes d'acte | `DMA` |
| table des personnes concernées | `DMC` |

---

## 5. Vérifier

```sql
-- La séquence existe ?
SELECT sequence_name FROM user_sequences WHERE sequence_name = 'SEQ_MATABLE';

-- La fonction est VALID ?
SELECT object_name, status FROM user_objects WHERE object_name = 'GETSEQMATABLE';

-- Appeler la fonction comme APJ (⚠ cela consomme un numéro)
SELECT GETSEQMATABLE FROM dual;
```

Les noms sont en **majuscules** dans les `WHERE`, parce qu'Oracle les range ainsi.

---

## 6. Les erreurs fréquentes

| Erreur | Cause | Solution |
|---|---|---|
| `ORA-00904: "GETSEQMATABLE": invalid identifier` | la fonction n'existe pas, ou son nom est mal écrit dans `preparePk` | créer la fonction, ou corriger le nom |
| `ORA-00904` alors que la séquence existe | `preparePk` a reçu le nom de la **séquence** au lieu de celui de la **fonction** | mettre `GETSEQ...`, pas `SEQ_...` |
| la fonction est `INVALID` | la séquence n'existait pas encore, ou il y a une faute de frappe | `SHOW ERRORS FUNCTION GETSEQMATABLE` ; créer la séquence **avant** |
| rien ne se passe après `END;` | il manque le `/`, ou il n'est pas seul sur sa ligne | ajouter `/` sur sa propre ligne |
| `ORA-00955: name is already used` | le script est relancé et la séquence existe déjà | ne pas relancer le `CREATE SEQUENCE` (la fonction, avec `OR REPLACE`, peut l'être) |
| `ORA-00001: unique constraint violated` | des id ont été écrits à la main, et la séquence est en retard | voir le §9 de [creer_une_sequence.md](../cinema/apprentissageAPJ/creer_une_sequence.md) |

Les « trous » dans les numéros (`COM000001`, puis `COM000004`…) sont **normaux** : un numéro consommé ne revient jamais, même si l'insertion est annulée. Un id doit être unique, pas forcément continu.

---

## 7. Checklist

1. ☐ `id VARCHAR2(100) PRIMARY KEY` dans la table
2. ☐ `CREATE SEQUENCE SEQ_MATABLE;` **avant** la fonction
3. ☐ la fonction `GETSEQMATABLE`, terminée par `/` seul sur sa ligne
4. ☐ la fonction est `VALID` (`user_objects`)
5. ☐ `preparePk("XXX", "GETSEQMATABLE")` : le **nom de la fonction**
6. ☐ un préfixe utilisé par aucune autre table
7. ☐ les données de test passent par `'XXX' || LPAD(GETSEQMATABLE, 6, '0')`
