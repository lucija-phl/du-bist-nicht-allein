import { Component, signal } from '@angular/core';
import { Kopf } from './kopf/kopf';
import { Start } from './start/start';
import { Geschichten } from './geschichten/geschichten';
import { Teilen } from './teilen/teilen';
import { Hilfe } from './hilfe/hilfe';
import { Vermittlung } from './vermittlung/vermittlung';
import { UeberUns } from './ueber-uns/ueber-uns';
import { Fuss } from './fuss/fuss';
import { TeilenDialog } from './teilen-dialog/teilen-dialog';

/**
 * Die ganze Seite als One-Pager: die Abschnitte stehen untereinander,
 * jeder Abschnitt ist eine eigene Komponente.
 */
@Component({
  selector: 'app-root',
  imports: [Kopf, Start, Geschichten, Teilen, Hilfe, Vermittlung, UeberUns, Fuss, TeilenDialog],
  templateUrl: './app.html',
  styleUrl: './app.scss',
})
export class App {
  /** Hell/Dunkel-Modus, wird an die Abschnitte weitergegeben */
  protected readonly hell = signal(false);

  protected modusWechseln(): void {
    this.hell.update((h) => !h);
    document.documentElement.classList.toggle('hell', this.hell());
  }
}
