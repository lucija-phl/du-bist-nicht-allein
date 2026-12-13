import { Component, inject, input } from '@angular/core';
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

  /** Farbe einer Hauptkategorie laut Farbcode */
  protected color(category: string): string {
    return categoryColor(category, this.light());
  }
}
