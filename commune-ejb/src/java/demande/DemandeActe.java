package demande;

import bean.ClassMere;
import java.sql.Connection;
import java.sql.Date;

/**
 * Une demande d'acte (la MÈRE). Ses lignes : les personnes concernées (DemandeActeConcerne).
 *
 * etat : 1 = créée (en attente), 11 = validée (acte délivré), 10 = rejetée, 0 = annulée.
 */
public class DemandeActe extends ClassMere {

    // ① Un attribut par colonne, même nom
    private String id;
    private String idacte;        // quel acte
    private String iddemandeur;   // qui le demande (pas forcément la personne concernée)
    private String idcommune;     // la mairie qui délivre et encaisse
    private Date daty;            // date de la demande
    private double montant;       // prix payé, recopié depuis l'acte
    private int etat;

    // ② Le constructeur donne la table, la classe des lignes et la colonne de liaison
    public DemandeActe() throws Exception {
        super.setNomTable("DEMANDEACTE");
        this.setNomClasseFille("demande.DemandeActeConcerne");
        this.setLiaisonFille("iddemandeacte");
    }

    // ③ La clé : préfixe + fonction Oracle
    @Override
    public void construirePK(Connection c) throws Exception {
        this.preparePk("DMA", "GETSEQDEMANDEACTE");   // -> DMA000001...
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
    public String getIddemandeur() { return iddemandeur; }
    public void setIddemandeur(String iddemandeur) { this.iddemandeur = iddemandeur; }
    public String getIdcommune() { return idcommune; }
    public void setIdcommune(String idcommune) { this.idcommune = idcommune; }
    public Date getDaty() { return daty; }
    public void setDaty(Date daty) { this.daty = daty; }
    public double getMontant() { return montant; }
    public void setMontant(double montant) { this.montant = montant; }
    public int getEtat() { return etat; }
    public void setEtat(int etat) { this.etat = etat; }
}
