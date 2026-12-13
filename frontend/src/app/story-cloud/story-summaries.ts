import { Injectable, computed, inject, signal } from '@angular/core';
import { forkJoin, map, of, switchMap } from 'rxjs';
import { Api, MAX_PAGE_SIZE, StoryList, StorySummary } from '../api';

/**
 * Textanfaenge aller Geschichten fuer die Liste. Werden beim ersten Oeffnen der Liste einmal
 * seitenweise geladen (je 100) und bleiben fuer den Besuch erhalten.
 * Das Backend liefert sie neueste zuerst; diese Reihenfolge nutzt die Liste zum Sortieren.
 */
@Injectable({ providedIn: 'root' })
export class StorySummaries {
  private readonly api = inject(Api);

  readonly state = signal<'idle' | 'loading' | 'done' | 'failed'>('idle');
  private readonly items = signal<StorySummary[]>([]);

  /** id -> Textanfang und Rang (0 = neueste) */
  readonly byId = computed(
    () => new Map(this.items().map((s, rank) => [s.id, { summary: s, rank }])),
  );

  load(): void {
    if (this.state() === 'loading' || this.state() === 'done') return;
    this.state.set('loading');
    this.api
      .stories(MAX_PAGE_SIZE, 0)
      .pipe(
        switchMap((first) => {
          // restliche Seiten gleichzeitig holen
          const rest: ReturnType<Api['stories']>[] = [];
          for (let offset = MAX_PAGE_SIZE; offset < first.total; offset += MAX_PAGE_SIZE) {
            rest.push(this.api.stories(MAX_PAGE_SIZE, offset));
          }
          return rest.length
            ? forkJoin(rest).pipe(map((pages: StoryList[]) => [first, ...pages]))
            : of([first]);
        }),
      )
      .subscribe({
        next: (pages) => {
          // doppelte ids (falls sich zwischen den Seiten etwas verschoben hat) nur einmal
          const seen = new Set<number>();
          this.items.set(
            pages.flatMap((p) => p.items).filter((s) => !seen.has(s.id) && !!seen.add(s.id)),
          );
          this.state.set('done');
        },
        error: () => this.state.set('failed'),
      });
  }
}
