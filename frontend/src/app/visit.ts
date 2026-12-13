import { Injectable, signal } from '@angular/core';

/** Altersgruppen, nach denen die Inhaltswarnung fragt */
export type AgeGroup = 'under-14' | '14-17' | '18-plus';

export const AGE_GROUPS: { value: AgeGroup; label: string }[] = [
  { value: 'under-14', label: 'Unter 14' },
  { value: '14-17', label: '14 bis 17' },
  { value: '18-plus', label: '18 oder älter' },
];

const STORAGE_KEY = 'visit';

/**
 * Zustand des aktuellen Besuchs: wurde die Inhaltswarnung bestaetigt, und welche Altersgruppe wurde gewaehlt.
 * Nur im sessionStorage gespeichert: bleibt in diesem Browser-Tab und ist nach dem Besuch weg.
 * Nichts geht an den Server. Spaeter koennen Abschnitte mit ageGroup() altersgerechte Inhalte zeigen.
 * Die Altersgruppe ist Pflicht: ist ein gespeicherter Wert nicht mehr gueltig, wird erneut gefragt.
 */
@Injectable({ providedIn: 'root' })
export class Visit {
  private readonly saved = this.load();

  readonly confirmed = signal(this.saved !== null);
  readonly ageGroup = signal<AgeGroup | null>(this.saved?.ageGroup ?? null);

  /** Bestaetigt die Inhaltswarnung mit der gewaehlten Altersgruppe */
  confirm(ageGroup: AgeGroup): void {
    this.ageGroup.set(ageGroup);
    this.confirmed.set(true);
    try {
      sessionStorage.setItem(STORAGE_KEY, JSON.stringify({ ageGroup }));
    } catch {
      // Speicher gesperrt (z. B. strenge Datenschutz-Einstellungen): dann wird nach dem Neuladen erneut gefragt
    }
  }

  private load(): { ageGroup: AgeGroup } | null {
    try {
      const value = JSON.parse(sessionStorage.getItem(STORAGE_KEY) ?? 'null');
      return AGE_GROUPS.some((g) => g.value === value?.ageGroup) ? value : null;
    } catch {
      return null;
    }
  }
}
