package demande;

import bean.ClassFille;
import java.sql.Connection;

/**
 * Une personne concernée par une demande d'acte, avec son rôle (la FILLE).
 * Colonne de liaison vers la mère : iddemandeacte.
 * Les contrôles sur l'ensemble des lignes sont dans DemandeActe.createObject.
 */
public class DemandeActeConcerne extends ClassFille {

    // ① Un attribut par colonne, même nom
    private String id;
    private String iddemandeacte;   // la demande (la mère) ; remplie par APJ
    private String idpersonne;      // la personne concernée
    private String idroleacte;      // son rôle dans l'acte (Titulaire...)

    // ② Le constructeur donne la table, la mère et la colonne de liaison
    public DemandeActeConcerne() throws Exception {
        super.setNomTable("DEMANDEACTECONCERNE");
        this.setNomClasseMere("demande.DemandeActe");
        this.setLiaisonMere("iddemandeacte");
    }

    // ③ La clé : préfixe + fonction Oracle
    @Override
    public void construirePK(Connection c) throws Exception {
        this.preparePk("DMC", "GETSEQDEMANDEACTECONCERNE");   // -> DMC000001...
        this.setId(makePK(c));
    }

    // ④ La clé, et le lien vers la mère
    @Override public String getTuppleID()       { return id; }
    @Override public String getAttributIDName() { return "id"; }
    @Override public String getNomClasseMere()  { return "demande.DemandeActe"; }
    @Override public String getLiaisonMere()    { return "iddemandeacte"; }

    // ⑤ Getters / setters pour CHAQUE attribut
    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getIddemandeacte() { return iddemandeacte; }
    public void setIddemandeacte(String iddemandeacte) { this.iddemandeacte = iddemandeacte; }
    public String getIdpersonne() { return idpersonne; }
    public void setIdpersonne(String idpersonne) { this.idpersonne = idpersonne; }
    public String getIdroleacte() { return idroleacte; }
    public void setIdroleacte(String idroleacte) { this.idroleacte = idroleacte; }
}
