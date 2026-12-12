import { Component } from '@angular/core';
import { scrollenZu } from '../seite';

/** Fußzeile mit rechtlichen Links und Partnerlogos */
@Component({
  selector: 'app-fuss',
  templateUrl: './fuss.html',
  styleUrl: './fuss.scss',
})
export class Fuss {
  protected readonly scrollenZu = scrollenZu;
}
