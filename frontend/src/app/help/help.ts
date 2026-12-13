import { Component, computed, inject, input, signal } from '@angular/core';
import { forkJoin, map, of, switchMap } from 'rxjs';
import { categoryColor } from '../story-data';
import { Api, HelpOffer } from '../api';

/** Ein Hilfsangebot mit den Hauptkategorien, bei denen es hilft */
interface OfferCard extends HelpOffer {
  categories: string[];
  /** Kurzzeichen im Kreis statt Logo, z. B. "HA" fuer HateAid */
  monogram: string;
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

  /** Notrufnummern bleiben fest im Frontend: sie sollen auch ohne Backend funktionieren */
  protected readonly hotlines = [
    { name: 'Notruf', number: '110', tel: '110' },
    { name: 'Hilfetelefon Gewalt gegen Frauen', number: '116 016', tel: '116016' },
    { name: 'Nummer gegen Kummer', number: '116 111', tel: '116111' },
    { name: 'Weisser Ring', number: '116 006', tel: '116006' },
  ];

  /** alle Beratungsangebote aus der Datenbank, mit ihren Kategorien */
  protected readonly offers = signal<OfferCard[]>([]);
  /** Kategorien, nach denen man filtern kann (Hauptkategorien ohne "Sonstige") */
  protected readonly categories = signal<string[]>([]);
  protected readonly filter = signal<string | null>(null);
  protected readonly loadFailed = signal(false);

  protected readonly visible = computed(() => {
    const f = this.filter();
    return f ? this.offers().filter((o) => o.categories.includes(f)) : this.offers();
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
              monogram: monogram(o.name),
              domain: domain(o.url),
            })),
          );
        },
        error: () => this.loadFailed.set(true),
      });
  }

  protected selectCategory(name: string): void {
    this.filter.set(this.filter() === name ? null : name);
  }

  /** Farbe einer Kategorie laut Farbcode */
  protected color(category: string): string {
    return categoryColor(category, this.light());
  }
}

const SMALL_WORDS = new Set(['gegen', 'für', 'der', 'die', 'das', 'und', 'von']);

/**
 * Kurzzeichen statt Logo (wir laden bewusst keine fremden Logos: keine Anfragen an andere Server).
 * "aktiv gegen digitale Gewalt (bff)" -> "bff", "WEISSER RING" -> "WR", "HateAid" -> "HA"
 */
export function monogram(name: string): string {
  const short = name.match(/\(([^)]+)\)/);
  if (short) return short[1];
  // Endung wie ".net" zaehlt nicht als Wort
  const words = name
    .replace(/\.[a-z]{2,4}$/, '')
    .split(/[\s-]+/)
    .filter((w) => w && !SMALL_WORDS.has(w.toLowerCase()));
  if (words.length > 1) {
    // erstes und letztes Wort: "Nummer gegen Kummer" -> "NK"
    return (words[0][0] + words[words.length - 1][0]).toUpperCase();
  }
  const caps = name.match(/[A-ZÄÖÜ]/g) ?? [];
  // CamelCase wie HateAid oder StopNCII: die ersten zwei Grossbuchstaben;
  // ganz gross (JUUUPORT) oder ganz klein: der erste Buchstabe
  const camel = caps.length >= 2 && name !== name.toUpperCase();
  return camel ? caps.slice(0, 2).join('') : name[0].toUpperCase();
}

/** "https://www.hateaid.org/betroffenenberatung/" -> "hateaid.org" */
export function domain(url: string): string {
  try {
    return new URL(url).hostname.replace(/^www\./, '');
  } catch {
    return url;
  }
}
