import { Component, computed, inject, input, signal } from '@angular/core';
import { forkJoin, map, of, switchMap } from 'rxjs';
import { categoryColor } from '../story-data';
import { Api, HelpOffer } from '../api';

/** Ein Hilfsangebot mit den Hauptkategorien, bei denen es hilft */
interface OfferCard extends HelpOffer {
  categories: string[];
  /** hilft bei allen Formen digitaler Gewalt (allgemeines Angebot) */
  forAll: boolean;
  /** Adresse ohne https:// und www., z. B. "hateaid.org" */
  domain: string;
}

/** 04 Hilfe: Notrufnummern und Beratungsangebote als Karten */
@Component({
  selector: 'app-help',
  templateUrl: './help.html',
  styleUrl: './help.scss',
})
export class Help {
  readonly light = input(false);
  private readonly api = inject(Api);

  /**
   * Die wichtigsten Nummern, die rund um die Uhr erreichbar sind. Bleiben fest im Frontend:
   * sie sollen auch ohne Backend funktionieren. Alle weiteren Stellen stehen in den Karten darunter.
   */
  protected readonly hotlines = [
    { name: 'Polizei-Notruf', note: 'Wenn du in Gefahr bist oder bedroht wirst', number: '110', tel: '110' },
    { name: 'TelefonSeelsorge', note: 'Für alle, die reden möchten, anonym und kostenlos', number: '0800 111 0 111', tel: '08001110111' },
    { name: 'Hilfetelefon Gewalt gegen Frauen', note: 'Beratung auch zu digitaler Gewalt, in vielen Sprachen', number: '116 016', tel: '116016' },
  ];

  /** alle Beratungsangebote aus der Datenbank, mit ihren Kategorien */
  protected readonly offers = signal<OfferCard[]>([]);
  /** Kategorien, nach denen man filtern kann (Hauptkategorien ohne "Sonstige") */
  protected readonly categories = signal<string[]>([]);
  /** Zielgruppen, nach denen man filtern kann, z. B. "Kinder und Jugendliche" */
  protected readonly audiences = computed(() => [
    ...new Set(this.offers().flatMap((o) => (o.audience ? [o.audience] : []))),
  ]);
  /** gewaehlter Filter: eine Kategorie oder eine Zielgruppe */
  protected readonly filter = signal<string | null>(null);
  protected readonly loadFailed = signal(false);
  /** aufgeklappte Karten: unter "Alle" keine, bei einem Filter alle passenden */
  protected readonly expanded = signal<ReadonlySet<number>>(new Set());

  /** "Alle" zeigt wirklich alle; ein Filter die passenden (Kategorie oder Zielgruppe) */
  protected readonly visible = computed(() => {
    const f = this.filter();
    return f ? this.offers().filter((o) => o.categories.includes(f) || o.audience === f) : this.offers();
  });

  constructor() {
    this.api
      .options()
      .pipe(
        // "Sonstige" hat bewusst keine eigenen Angebote (das Backend liefert dann alle)
        map((o) => o.categories.filter((c) => c.name !== 'Sonstige')),
        switchMap((categories) =>
          forkJoin({
            categories: of(categories.map((c) => c.name)),
            // ohne Kategorie: alle Angebote
            all: this.api.helpOffers([]),
            perCategory: forkJoin(
              categories.map((c) => this.api.helpOffers([c.id]).pipe(map((offers) => ({ category: c.name, offers })))),
            ),
          }),
        ),
      )
      .subscribe({
        next: ({ categories, all, perCategory }) => {
          this.categories.set(categories);
          this.offers.set(
            all.map((o) => ({
              ...o,
              categories: perCategory.filter((p) => p.offers.some((x) => x.id === o.id)).map((p) => p.category),
              forAll: perCategory.every((p) => p.offers.some((x) => x.id === o.id)),
              domain: domain(o.url),
            })),
          );
        },
        error: () => this.loadFailed.set(true),
      });
  }

  /** Filter setzen (nochmal klicken = "Alle"); bei einem Filter sind die Karten gleich aufgeklappt */
  protected selectCategory(name: string | null): void {
    this.filter.set(name === null || this.filter() === name ? null : name);
    this.expanded.set(new Set(this.filter() ? this.visible().map((o) => o.id) : []));
  }

  /** eine Karte auf- oder zuklappen */
  protected toggle(id: number): void {
    const next = new Set(this.expanded());
    if (!next.delete(id)) next.add(id);
    this.expanded.set(next);
  }

  /** Farbe einer Kategorie laut Farbcode */
  protected color(category: string): string {
    return categoryColor(category, this.light());
  }
}

/** "https://www.hateaid.org/betroffenenberatung/" -> "hateaid.org" */
export function domain(url: string): string {
  try {
    return new URL(url).hostname.replace(/^www\./, '');
  } catch {
    return url;
  }
}
