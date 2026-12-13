import { Component, inject, input, signal } from '@angular/core';
import { ParticleBubbles } from '../particle-bubbles/particle-bubbles';
import { scrollToSection } from '../page';
import { Api } from '../api';

/** 01 Hero: Einstiegsbereich mit den Partikel-Bubbles und dem Einleitungstext */
@Component({
  selector: 'app-hero',
  imports: [ParticleBubbles],
  templateUrl: './hero.html',
  styleUrl: './hero.scss',
})
export class Hero {
  readonly light = input(false);

  /** Anzahl aller geteilten Geschichten aus der Datenbank; null = (noch) unbekannt, dann kein Zaehler */
  protected readonly total = signal<number | null>(null);
  protected readonly scrollToSection = scrollToSection;

  constructor() {
    // limit=1: die Antwort enthaelt "total", schickt aber nur eine Geschichte mit (winzige Anfrage)
    inject(Api)
      .stories(1, 0)
      .subscribe({
        next: (page) => this.total.set(page.total),
        error: () => this.total.set(null), // ohne Backend lieber keine Zahl als eine falsche
      });
  }
}
