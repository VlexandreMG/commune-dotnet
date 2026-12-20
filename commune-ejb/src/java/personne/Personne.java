package personne;

import bean.ClassMAPTable;
import java.sql.Connection;
import java.sql.Date;

public class Personne extends ClassMAPTable {

    // ① Un attribut par colonne, même nom
    private String id;
    private String nom;
    private String prenom;
    private String sexe;            // 'M' ou 'F'
    private Date datenaissance;     // peut être vide (inconnue)
    private String lieunaissance;
    private Date datedeces;         // vide tant que la personne est vivante
    private String cin;             // vide pour un enfant
    private String idpere;          // une autre PERSONNE, ou vide
    private String idmere;          // une autre PERSONNE, ou vide

    // ② Le constructeur donne le nom de la table
    public Personne() {
        this.setNomTable("PERSONNE");
    }

    // ③ La clé : préfixe + fonction Oracle
    @Override
    public void construirePK(Connection c) throws Exception {
        this.preparePk("PRS", "GETSEQPERSONNE");   // -> PRS000001, PRS000002...
        this.setId(makePK(c));
    }

    // ④ Dire à APJ quel attribut est la clé
    @Override public String getTuppleID()       { return id; }
    @Override public String getAttributIDName() { return "id"; }

    // ⑤ Getters / setters pour CHAQUE attribut
    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getNom() { return nom; }
    public void setNom(String nom) { this.nom = nom; }
    public String getPrenom() { return prenom; }
    public void setPrenom(String prenom) { this.prenom = prenom; }
    public String getSexe() { return sexe; }
    public void setSexe(String sexe) { this.sexe = sexe; }
    public Date getDatenaissance() { return datenaissance; }
    public void setDatenaissance(Date datenaissance) { this.datenaissance = datenaissance; }
    public String getLieunaissance() { return lieunaissance; }
    public void setLieunaissance(String lieunaissance) { this.lieunaissance = lieunaissance; }
    public Date getDatedeces() { return datedeces; }
    public void setDatedeces(Date datedeces) { this.datedeces = datedeces; }
    public String getCin() { return cin; }
    public void setCin(String cin) { this.cin = cin; }
    public String getIdpere() { return idpere; }
    public void setIdpere(String idpere) { this.idpere = idpere; }
    public String getIdmere() { return idmere; }
    public void setIdmere(String idmere) { this.idmere = idmere; }
}
