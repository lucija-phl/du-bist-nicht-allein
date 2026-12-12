import { Component, input, output } from '@angular/core';
import { AUSSTIEG_URL, scrollenZu } from '../seite';

/** Feste Kopfzeile mit Navigation, „Verlassen“ und Hell/Dunkel-Schalter */
@Component({
  selector: 'app-kopf',
  templateUrl: './kopf.html',
  styleUrl: './kopf.scss',
})
export class Kopf {
  readonly hell = input(false);
  readonly modusWechseln = output<void>();

  protected readonly ausstiegUrl = AUSSTIEG_URL;
  protected readonly scrollenZu = scrollenZu;
}
