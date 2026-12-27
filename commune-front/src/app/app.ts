import { Component, computed, signal } from '@angular/core';


interface Commune {
  id: string;
  libelle: string;
}

interface Fokontany {
  id: string;
  libelle: string;
  idcommune: string;
}

interface Logement {
  id: string;
  libelle: string;
  idfokontany: string;
}

@Component({
  selector: 'app-root',
  templateUrl: './app.html',
  styleUrl: './app.css'
})

export class App {
  titre = "Choisir une commune";

  logements: Logement[] = [
    { id: 'LOG000001', libelle: 'Lot A 12', idfokontany: 'FKT000001' },
    { id: 'LOG000002', libelle: 'Lot A 15', idfokontany: 'FKT000001' },
    { id: 'LOG000003', libelle: 'Lot B 3', idfokontany: 'FKT000003' }
  ];

  fokontany: Fokontany[] = [
    { id: 'FKT000001', libelle: 'Analakely', idcommune: 'COM000001' },
    { id: 'FKT000002', libelle: 'Isotry', idcommune: 'COM000001' },
    { id: 'FKT000003', libelle: 'Mahazoarivo', idcommune: 'COM000002' }
  ];

  communes: Commune[] = [
    {id: 'COM000001', libelle: "Antananarivo"},
    {id: 'COM000002', libelle: "Antsirabe"}
  ];

  communeChoisie = signal<Commune |null>(null);

  fokontanyChoisie = signal<Fokontany |null>(null);

  fokontanyAffiches = computed(() =>
    this.fokontany.filter(f => f.idcommune === this.communeChoisie()?.id)
  );

  logementAffiches = computed(() =>
    this.logements.filter(l => l.idfokontany === this.fokontanyChoisie()?.id)
  );
  
  choisir(c: Commune) {
    this.communeChoisie.set(c);
    this.fokontanyChoisie.set(null);
  }

 choisirFk(f: Fokontany) {
    this.fokontanyChoisie.set(f);
  } 

  annuler() {
    this.communeChoisie.set(null);
    this.fokontanyChoisie.set(null);
  }

  annulerFk() {
    this.fokontanyChoisie.set(null);
  }
}
