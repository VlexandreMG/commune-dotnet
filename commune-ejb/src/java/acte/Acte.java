package acte;

import bean.ClassMAPTable;
import java.sql.Connection;

/**
 * Un type d'acte : certificat de résidence, acte de naissance...
 * prix = prix ACTUEL ; le prix payé est recopié dans DemandeActe.montant.
 */
public class Acte extends ClassMAPTable {

    // ① Un attribut par colonne, même nom
    private String id;
    private String libelle;
    private double prix;

    // ② Le constructeur donne le nom de la table
    public Acte() {
        this.setNomTable("ACTE");
    }

    // ③ La clé : préfixe + fonction Oracle
    @Override
    public void construirePK(Connection c) throws Exception {
        this.preparePk("ACT", "GETSEQACTE");   // -> ACT000001...
        this.setId(makePK(c));
    }

    // ④ Dire à APJ quel attribut est la clé
    @Override public String getTuppleID()       { return id; }
    @Override public String getAttributIDName() { return "id"; }

    // ⑤ Getters / setters pour CHAQUE attribut
    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getLibelle() { return libelle; }
    public void setLibelle(String libelle) { this.libelle = libelle; }
    public double getPrix() { return prix; }
    public void setPrix(double prix) { this.prix = prix; }
}
