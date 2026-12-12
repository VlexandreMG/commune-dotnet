# GESTION DE COMMUNE

Commune:
- misy fokotany maro2
  - misy logement (lot)maro2
    - Olona


- Tsy maintsy rattaché@ logment ny olona ao @ commune ao @ fokotany
- Garde-na daholo ny historique rehetra

- FIdiranmbola ny commune: ACTE
  - ACTE DE NAISSANCE (bulletn de nassance)
  - ACTE DE DECES (maty)
  - RESIDENCE 
  - Teraka => enregistrer dans le systeme
    - mombamoba azy 
    - affiliation (RAD)
  - Manambady
    - Rehefa Mariage d tsy maintsy ny ray @ izy mivady ao amle commune
      - Saisie olona vaovao raha olona avy any ivelany
    - Mety sady misy acte de fifindra-monina
  - Divorce
  - Certification: conforme-na amle originale (mitondra poocopie sy originale d tena conforme)
  - Legalisation: siganture oe tena mitovy
  - Mifindra monina 
    - avy any ivelany no miditra => mampiditra olona ao @ commune, rattache-na @ logment
    - inter-logemnet (meme commune na meme fokotany)
  - Demande de CIN


- Afffiliation: vady sy zanaka ihany


- Demande d acte: misy mangataka fa tsy votery le concerné
  - Iza le mangataka?
  - Ho an iza?

- Fiche olona:
  - information rehetra momba ny olona: historique des actes, trano, date nialana tao @ commune,...
  - COORDONNE GEOGRAPHIQUE anle trano hoe aiza

- Dashboard:
  - Otrinona ny vola niditra(acte) amty date ty?
  - dashboard par fokotany
  - dashboard par logement


- Manamboatra mba paozina bulletin de naissance, residence,...




- Commune
  - id
  - libelle
- Fokotany
  - id
  - libelle
  - idCommune
- Logement
  - id
  - libelle
  - idFokotany
- Personne
  - id
  - nom
  - date_naissance
  - id_pere
  - id_mere
  - id_partenaire
  - id_logement

- Acte
  - id
  - libelle
  - prix
- HistoActe
  - id
  - libelle
  - prix
  - date

- Demande_Acte
  - id
  - idActe
  - idDemandeur
  - idConcerne
  - date

- Informations
  - id
  - libelle

- Acte_info
  - id
  - idActe
  - idInformations


- Acte_info_valeur
  - id
  - idDemandeActe
  - id_Acte_info
  - valeur