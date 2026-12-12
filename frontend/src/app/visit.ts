import { Injectable, signal } from '@angular/core';

/** Age groups asked for in the content warning */
export type AgeGroup = 'under-14' | '14-17' | '18-plus';

export const AGE_GROUPS: { value: AgeGroup; label: string }[] = [
  { value: 'under-14', label: 'Unter 14' },
  { value: '14-17', label: '14 bis 17' },
  { value: '18-plus', label: '18 oder älter' },
];

const STORAGE_KEY = 'visit';

/**
 * State of the current visit: has the content warning been confirmed, and which age group was chosen.
 * Stored in sessionStorage only, so it stays in this browser tab and is gone after the visit.
 * Nothing is sent to the server. Later, sections can use ageGroup() to show age-appropriate content.
 * The age group is required: a stored value that is no longer valid means the visitor is asked again.
 */
@Injectable({ providedIn: 'root' })
export class Visit {
  private readonly saved = this.load();

  readonly confirmed = signal(this.saved !== null);
  readonly ageGroup = signal<AgeGroup | null>(this.saved?.ageGroup ?? null);

  /** Confirms the content warning with the chosen age group */
  confirm(ageGroup: AgeGroup): void {
    this.ageGroup.set(ageGroup);
    this.confirmed.set(true);
    try {
      sessionStorage.setItem(STORAGE_KEY, JSON.stringify({ ageGroup }));
    } catch {
      // storage blocked (e.g. strict privacy settings): it is then asked again on reload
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
