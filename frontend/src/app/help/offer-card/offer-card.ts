import { Component, computed, input, model } from '@angular/core';
import { HelpOffer } from '../../api';
import { categoryColor } from '../../story-data';

/**
 * Ein Hilfsangebot als Karte zum Auf- und Zuklappen (Stil der Glossar-Karte neben der Wolke).
 * Wird auf der Hilfe-Seite und im Formular nach dem Absenden benutzt; Host ist ein <li>.
 */
@Component({
  selector: 'li[app-offer-card]',
  templateUrl: './offer-card.html',
  styleUrl: './offer-card.scss',
  host: { class: 'offer-card', '[class.open]': 'expanded()' },
})
export class OfferCard {
  readonly offer = input.required<HelpOffer>();
  /** Hauptkategorien, bei denen das Angebot hilft (leer: keine Kategorie-Pills) */
  readonly categories = input<string[]>([]);
  /** hilft bei allen Formen digitaler Gewalt */
  readonly forAll = input(false);
  readonly light = input(false);
  readonly expanded = model(false);

  protected readonly domain = computed(() => domain(this.offer().url));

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
