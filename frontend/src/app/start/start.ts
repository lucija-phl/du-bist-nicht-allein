import { Component, input } from '@angular/core';
import { PartikelBubbles } from '../partikel-bubbles/partikel-bubbles';
import { scrollenZu } from '../seite';

/** 01 Start: Einstieg mit Partikel-Bubbles */
@Component({
  selector: 'app-start',
  imports: [PartikelBubbles],
  templateUrl: './start.html',
  styleUrl: './start.scss',
})
export class Start {
  readonly hell = input(false);

  /** Anzahl aller geteilten Geschichten */
  protected readonly gesamt = 250;
  protected readonly scrollenZu = scrollenZu;
}
