import { Component, computed, inject, input } from '@angular/core';
import { categoryColor } from '../../../story-data';
import { ShareForm, MAX_CATEGORIES } from '../../share-form';

/** Schritt 8: Kategorien waehlen (Vorschlaege aus der Pruefung, eigene Kategorie) */
@Component({
  selector: 'app-step-category',
  templateUrl: './step-category.html',
  styleUrl: './step-category.scss',
})
export class StepCategory {
  protected readonly form = inject(ShareForm);

  readonly light = input(false);
  protected readonly maxCategories = MAX_CATEGORIES;

  /**
   * Auswahl gruppiert nach Hauptkategorie: Ueberschrift + Unterkategorien.
   * Eine Hauptkategorie ohne Unterkategorien ("Sonstige") ist selbst waehlbar, ohne Ueberschrift.
   */
  protected readonly groups = computed(() =>
    (this.form.options()?.categories ?? []).map((g) => ({
      id: g.id,
      name: g.name,
      heading: g.subcategories.length > 0,
      items: g.subcategories.length ? g.subcategories : [g],
    })),
  );

  /** Farbe einer Hauptkategorie laut Farbcode */
  protected color(category: string): string {
    return categoryColor(category, this.light());
  }
}
