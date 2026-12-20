package acte;

import bean.ClassMAPTable;
import java.sql.Connection;

/**
 * Un rôle attendu par un acte, avec le nombre exact de personnes.
 * Ex. : certificat de résidence -> 1 Titulaire.
 */
public class ActeRole extends ClassMAPTable {

    // ① Un attribut par colonne, même nom
    private String id;
    private String idacte;
    private String idroleacte;
    private int nombre;          // combien de personnes avec ce rôle

    // ② Le constructeur donne le nom de la table
    public ActeRole() {
        this.setNomTable("ACTEROLE");
    }

    // ③ La clé : préfixe + fonction Oracle
    @Override
    public void construirePK(Connection c) throws Exception {
        this.preparePk("ACR", "GETSEQACTEROLE");   // -> ACR000001...
        this.setId(makePK(c));
    }

    // ④ Dire à APJ quel attribut est la clé
    @Override public String getTuppleID()       { return id; }
    @Override public String getAttributIDName() { return "id"; }

    // ⑤ Getters / setters pour CHAQUE attribut
    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getIdacte() { return idacte; }
    public void setIdacte(String idacte) { this.idacte = idacte; }
    public String getIdroleacte() { return idroleacte; }
    public void setIdroleacte(String idroleacte) { this.idroleacte = idroleacte; }
    public int getNombre() { return nombre; }
    public void setNombre(int nombre) { this.nombre = nombre; }
}
