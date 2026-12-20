package territoire;

import bean.ClassMAPTable;
import java.sql.Connection;

public class Logement extends ClassMAPTable {

    // ① Un attribut par colonne, même nom
    private String id;
    private String libelle;
    private String idfokontany;   // le fokontany où se trouve le logement
    private double latitude;      // coordonnées GPS, en degrés
    private double longitude;

    // ② Le constructeur donne le nom de la table
    public Logement() {
        this.setNomTable("LOGEMENT");
    }

    // ③ La clé : préfixe + fonction Oracle
    @Override
    public void construirePK(Connection c) throws Exception {
        this.preparePk("LOG", "GETSEQLOGEMENT");   // -> LOG000001, LOG000002...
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
    public String getIdfokontany() { return idfokontany; }
    public void setIdfokontany(String idfokontany) { this.idfokontany = idfokontany; }
    public double getLatitude() { return latitude; }
    public void setLatitude(double latitude) { this.latitude = latitude; }
    public double getLongitude() { return longitude; }
    public void setLongitude(double longitude) { this.longitude = longitude; }
}
