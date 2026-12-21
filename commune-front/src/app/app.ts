import { Component, signal } from '@angular/core';


interface Commune {
  id: string;
  libelle: string;
}

@Component({
  selector: 'app-root',
  templateUrl: './app.html',
  styleUrl: './app.css'
})

export class App {
  titre = "Choisir une commune";

  communes: Commune[] = [
    {id: 'COM000001', libelle: "Antananarivo"},
    {id: 'COM000002', libelle: "Antsirabe"}
  ];

  communeChoisie = signal<Commune |null>(null);

  choisir(c: Commune) {
    this.communeChoisie.set(c);
  }

  annuler() {
    this.communeChoisie.set(null);
  }
}
