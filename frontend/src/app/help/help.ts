import { Component, inject, input, signal } from '@angular/core';
import { forkJoin, map, switchMap } from 'rxjs';
import { categoryColor } from '../story-data';
import { Api, HelpOffer } from '../api';

/** 04 Help: emergency numbers and counseling by category */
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

  /** Beratung nach Kategorie, aus der Datenbank (Kategorien + zugeordnete Hilfsangebote) */
  protected readonly counseling = signal<{ category: string; offers: HelpOffer[] }[]>([]);
  protected readonly loadFailed = signal(false);

  constructor() {
    this.api
      .options()
      .pipe(
        // "Sonstige" hat bewusst keine eigenen Angebote (das Backend liefert dann alle)
        map((o) => o.categories.filter((c) => c.name !== 'Sonstige')),
        switchMap((categories) =>
          forkJoin(
            categories.map((c) => this.api.helpOffers([c.id]).pipe(map((offers) => ({ category: c.name, offers })))),
          ),
        ),
      )
      .subscribe({
        next: (rows) => this.counseling.set(rows),
        error: () => this.loadFailed.set(true),
      });
  }

  /** Color of a category according to the color code */
  protected color(category: string): string {
    return categoryColor(category, this.light());
  }
}
