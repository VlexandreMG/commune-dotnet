package acte;

import bean.ClassMAPTable;
import java.sql.Connection;

/**
 * Le rôle d'une personne dans un acte : Titulaire, Enfant, Époux...
 * (table ROLEACTE, à ne pas confondre avec ROLES, les rôles des comptes APJ)
 */
public class RoleActe extends ClassMAPTable {

    // ① Un attribut par colonne, même nom
    private String id;
    private String libelle;

    // ② Le constructeur donne le nom de la table
    public RoleActe() {
        this.setNomTable("ROLEACTE");
    }

    // ③ La clé : préfixe + fonction Oracle
    @Override
    public void construirePK(Connection c) throws Exception {
        this.preparePk("ROL", "GETSEQROLEACTE");   // -> ROL000001...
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
}
