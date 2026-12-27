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

  fokontanyAffiches = computed(() =>
    this.fokontany.filter(f => f.idcommune === this.communeChoisie()?.id)
  );

  choisir(c: Commune) {
    this.communeChoisie.set(c);
  }

  annuler() {
    this.communeChoisie.set(null);
  }
}
