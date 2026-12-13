import { Component, input } from '@angular/core';
import { ParticleBubbles } from '../particle-bubbles/particle-bubbles';
import { scrollToSection } from '../page';

/** 01 Hero: Einstiegsbereich mit den Partikel-Bubbles */
@Component({
  selector: 'app-hero',
  imports: [ParticleBubbles],
  templateUrl: './hero.html',
  styleUrl: './hero.scss',
})
export class Hero {
  readonly light = input(false);

  /** Anzahl aller geteilten Geschichten */
  protected readonly total = 250;
  protected readonly scrollToSection = scrollToSection;
}
