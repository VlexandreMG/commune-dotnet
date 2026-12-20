package personne;

import bean.CGenUtil;
import bean.ClassMAPTable;
import java.sql.Connection;
import java.sql.Date;
import utils.CommuneUtil;

/**
 * Un séjour d'une personne dans un logement.
 * datefin vide = la personne habite encore ce logement (résidence en cours).
 */
public class Residence extends ClassMAPTable {

    // ① Un attribut par colonne, même nom
    private String id;
    private String idpersonne;   // qui habite
    private String idlogement;   // où
    private Date datedebut;      // depuis quand
    private Date datefin;        // jusqu'à quand (vide = encore là)

    // ② Le constructeur donne le nom de la table
    public Residence() {
        this.setNomTable("RESIDENCE");
    }

    // ③ La clé : préfixe + fonction Oracle
    @Override
    public void construirePK(Connection c) throws Exception {
        this.preparePk("RES", "GETSEQRESIDENCE");   // -> RES000001, RES000002...
        this.setId(makePK(c));
    }

    // ④ Dire à APJ quel attribut est la clé
    @Override public String getTuppleID()       { return id; }
    @Override public String getAttributIDName() { return "id"; }

    // ⑥ Les contrôles, juste avant l'enregistrement
    @Override
    public ClassMAPTable createObject(String u, Connection c) throws Exception {
        if (datedebut == null) {
            throw new Exception("La date d'arrivée dans le logement est obligatoire.");
        }
        if (datefin != null && datefin.before(datedebut)) {
            throw new Exception("La date de départ ne peut pas être avant la date d'arrivée.");
        }
        // Une seule résidence en cours par personne (la base le vérifie aussi :
        // index UX_RESIDENCE_EN_COURS ; ici, c'est pour afficher un message clair).
        if (datefin == null) {
            Object[] enCours = CGenUtil.rechercher(new Residence(), null, null, c,
                    " and idpersonne = '" + CommuneUtil.echapper(idpersonne) + "' and datefin is null");
            if (enCours != null && enCours.length > 0) {
                Residence r = (Residence) enCours[0];
                throw new Exception("Cette personne habite déjà le logement " + r.getIdlogement()
                        + " depuis le " + CommuneUtil.date(r.getDatedebut())
                        + ". Il faut d'abord enregistrer son départ de ce logement.");
            }
        }
        return super.createObject(u, c);   // ← c'est ici que se fait l'INSERT
    }

    // ⑤ Getters / setters pour CHAQUE attribut
    public String getId() { return id; }
    public void setId(String id) { this.id = id; }
    public String getIdpersonne() { return idpersonne; }
    public void setIdpersonne(String idpersonne) { this.idpersonne = idpersonne; }
    public String getIdlogement() { return idlogement; }
    public void setIdlogement(String idlogement) { this.idlogement = idlogement; }
    public Date getDatedebut() { return datedebut; }
    public void setDatedebut(Date datedebut) { this.datedebut = datedebut; }
    public Date getDatefin() { return datefin; }
    public void setDatefin(Date datefin) { this.datefin = datefin; }
}
