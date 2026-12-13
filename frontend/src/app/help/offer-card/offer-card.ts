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
  host: { class: 'offer-card', '[class.open]': 'expanded()', '[class.compact]': 'compact()' },
})
export class OfferCard {
  readonly offer = input.required<HelpOffer>();
  /** Hauptkategorien, bei denen das Angebot hilft (leer: keine Kategorie-Pills) */
  readonly categories = input<string[]>([]);
  /** hilft bei allen Formen digitaler Gewalt */
  readonly forAll = input(false);
  readonly light = input(false);
  readonly expanded = model(false);
  /**
   * kompakt (im Formular): der erste Satz steht schon zugeklappt unter dem Namen,
   * aufgeklappt kommen nur noch Rest, Zielgruppe und Link dazu; keine feste Hoehe
   */
  readonly compact = input(false);

  protected readonly domain = computed(() => domain(this.offer().url));
  protected readonly sentences = computed(() => splitFirstSentence(this.offer().description ?? ''));

  protected color(category: string): string {
    return categoryColor(category, this.light());
  }
}

/**
 * "Erster Satz. Rest." -> ["Erster Satz.", "Rest."]. Satzende: zwei Buchstaben vor dem Zeichen und
 * danach ein Grossbuchstabe, damit "z. B.", "z.B." oder "18. Geburtstag" nicht trennen.
 * Ist der erste Satz sehr kurz ("In einer Krise?"), kommt der naechste dazu.
 */
export function splitFirstSentence(text: string): [string, string] {
  const t = text.trim();
  const end = /[\p{L})"“”]{2}[.!?]\s+(?=\p{Lu})/gu;
  for (let m = end.exec(t); m; m = end.exec(t)) {
    const cut = m.index + m[0].trimEnd().length;
    if (cut >= 40) return [t.slice(0, cut), t.slice(cut).trim()];
  }
  return [t, ''];
}

/** "https://www.hateaid.org/betroffenenberatung/" -> "hateaid.org" */
export function domain(url: string): string {
  try {
    return new URL(url).hostname.replace(/^www\./, '');
  } catch {
    return url;
  }
}
