package demande;

import acte.Acte;
import acte.ActeRole;
import bean.CGenUtil;
import bean.ClassFille;
import bean.ClassMAPTable;
import bean.ClassMere;
import constante.ConstanteEtat;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;
import personne.Personne;
import utils.CommuneUtil;
import utilitaire.Utilitaire;

/**
 * Une demande d'acte (la MÈRE). Ses lignes : les personnes concernées (DemandeActeConcerne).
 *
 * etat : 1 = créée (en attente), 11 = validée (acte délivré), 10 = rejetée, 0 = annulée.
 * Remplis par createObject, jamais par l'écran : daty, montant, idcommune, etat.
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

    // ⑥ Les contrôles et les calculs, juste avant l'enregistrement
    @Override
    public ClassMAPTable createObject(String u, Connection c) throws Exception {

        // ── 1. CHARGER : l'acte et le demandeur doivent exister ──
        Acte acte = (Acte) CommuneUtil.parId(new Acte(), idacte, c);
        CommuneUtil.parId(new Personne(), iddemandeur, c);

        // ── 2. LES LIGNES : au moins une personne concernée, sans doublon ──
        ClassFille[] lignes = this.getFille();
        if (lignes == null || lignes.length == 0) {
            throw new Exception("Indiquez la personne concernée par l'acte.");
        }
        Set<String> personnes = new HashSet<String>();
        Map<String, Integer> nbParRole = new HashMap<String, Integer>();
        for (ClassFille f : lignes) {
            DemandeActeConcerne ligne = (DemandeActeConcerne) f;
            Personne p = (Personne) CommuneUtil.parId(new Personne(), ligne.getIdpersonne(), c);
            if (!personnes.add(p.getId())) {
                throw new Exception(nomComplet(p) + " est indiquée deux fois dans la demande.");
            }
            Integer nb = nbParRole.get(ligne.getIdroleacte());
            nbParRole.put(ligne.getIdroleacte(), nb == null ? 1 : nb + 1);
        }

        // ── 3. LES RÔLES : exactement ceux que l'acte attend (table ACTEROLE) ──
        Object[] attendus = CGenUtil.rechercher(new ActeRole(), null, null, c,
                " and idacte = '" + CommuneUtil.echapper(idacte) + "'");
        if (attendus == null || attendus.length == 0) {
            throw new Exception("L'acte « " + acte.getLibelle() + " » n'a pas de rôle paramétré (table ACTEROLE).");
        }
        Set<String> rolesAttendus = new HashSet<String>();
        for (Object o : attendus) {
            ActeRole ar = (ActeRole) o;
            rolesAttendus.add(ar.getIdroleacte());
            Integer nb = nbParRole.get(ar.getIdroleacte());
            if (nb == null || nb != ar.getNombre()) {
                throw new Exception("L'acte « " + acte.getLibelle() + " » attend " + ar.getNombre()
                        + " personne(s) avec le rôle " + ar.getIdroleacte() + ", et la demande en a "
                        + (nb == null ? 0 : nb) + ".");
            }
        }
        for (String role : nbParRole.keySet()) {
            if (!rolesAttendus.contains(role)) {
                throw new Exception("Le rôle " + role + " n'est pas prévu pour l'acte « " + acte.getLibelle() + " ».");
            }
        }

        // ── 4. CALCULER ce que l'écran ne doit pas fournir ──
        // La commune : celle où habite actuellement la (première) personne concernée.
        String idpersonne = ((DemandeActeConcerne) lignes[0]).getIdpersonne();
        this.setIdcommune(communeDeResidence(idpersonne, c));
        this.setMontant(acte.getPrix());                 // le prix d'aujourd'hui, figé dans la demande
        this.setDaty(Utilitaire.dateDuJourSql());
        this.setEtat(ConstanteEtat.getEtatCreer());       // 1 = créée, en attente

        // ── 5. ENREGISTRER : la demande, puis ses lignes, dans la même transaction ──
        return super.createObject(u, c);
    }

    /**
     * La commune où habite actuellement une personne :
     * résidence en cours → logement → fokontany → commune.
     */
    public static String communeDeResidence(String idpersonne, Connection c) throws Exception {
        String sql = "select f.idcommune from RESIDENCE r"
                + " join LOGEMENT l  on l.id = r.idlogement"
                + " join FOKONTANY f on f.id = l.idfokontany"
                + " where r.idpersonne = ? and r.datefin is null";
        PreparedStatement ps = c.prepareStatement(sql);
        try {
            ps.setString(1, idpersonne);
            ResultSet rs = ps.executeQuery();
            if (!rs.next()) {
                throw new Exception("La personne " + idpersonne
                        + " n'a pas de résidence en cours : impossible de savoir quelle commune délivre l'acte.");
            }
            return rs.getString(1);
        } finally {
            ps.close();
        }
    }

    private static String nomComplet(Personne p) {
        return p.getPrenom() == null ? p.getNom() : p.getPrenom() + " " + p.getNom();
    }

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
