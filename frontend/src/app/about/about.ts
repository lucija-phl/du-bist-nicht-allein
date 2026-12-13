import { Component, output, signal } from '@angular/core';

/** 06 Ueber uns, mit Code of Conduct und Datenschutz */
@Component({
  selector: 'app-about',
  templateUrl: './about.html',
  styleUrl: './about.scss',
})
export class About {
  /** Bittet die Seite, das Popup mit dem Code of Conduct zu zeigen */
  readonly showCodeOfConduct = output<void>();

  /** Impressum aufgeklappt? (startet zugeklappt) */
  protected readonly imprintOpen = signal(false);
}
