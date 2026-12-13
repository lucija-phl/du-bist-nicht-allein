import { Component, computed, inject, signal } from '@angular/core';
import { Header } from './header/header';
import { Hero } from './hero/hero';
import { Stories } from './stories/stories';
import { Share } from './share/share';
import { Help } from './help/help';
import { PersonalHelp } from './personal-help/personal-help';
import { About } from './about/about';
import { Footer } from './footer/footer';
import { ShareDialog } from './share-dialog/share-dialog';
import { CodeOfConductDialog } from './code-of-conduct-dialog/code-of-conduct-dialog';
import { ContentWarning } from './content-warning/content-warning';
import { Visit } from './visit';

/**
 * Die ganze Seite als One-Pager: die Abschnitte stehen untereinander,
 * und jeder Abschnitt ist eine eigene Komponente.
 */
@Component({
  selector: 'app-root',
  imports: [Header, Hero, Stories, Share, Help, PersonalHelp, About, Footer, ShareDialog, CodeOfConductDialog, ContentWarning],
  templateUrl: './app.html',
  styleUrl: './app.scss',
})
export class App {
  /** Hell-/Dunkelmodus, wird an die Abschnitte weitergegeben */
  protected readonly light = signal(false);

  /** Inhaltswarnung und Altersgruppe des aktuellen Besuchs */
  protected readonly visit = inject(Visit);
  /** Wert fuer das inert-Attribut: '' sperrt die Seite hinter der Inhaltswarnung, null gibt sie frei */
  protected readonly locked = computed(() => (this.visit.confirmed() ? null : ''));

  protected toggleMode(): void {
    this.light.update((l) => !l);
    document.documentElement.classList.toggle('light', this.light());
  }
}
