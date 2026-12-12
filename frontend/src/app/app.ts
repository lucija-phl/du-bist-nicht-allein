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
 * The whole page as a one-pager: the sections are stacked on top of each other,
 * and each section is its own component.
 */
@Component({
  selector: 'app-root',
  imports: [Header, Hero, Stories, Share, Help, PersonalHelp, About, Footer, ShareDialog, CodeOfConductDialog, ContentWarning],
  templateUrl: './app.html',
  styleUrl: './app.scss',
})
export class App {
  /** Light/dark mode, passed down to the sections */
  protected readonly light = signal(false);

  /** Content warning and age group of the current visit */
  protected readonly visit = inject(Visit);
  /** Value for the inert attribute: '' locks the page behind the content warning, null unlocks it */
  protected readonly locked = computed(() => (this.visit.confirmed() ? null : ''));

  protected toggleMode(): void {
    this.light.update((l) => !l);
    document.documentElement.classList.toggle('light', this.light());
  }
}
