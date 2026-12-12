import { Component, input } from '@angular/core';
import { GeschichtenWolke } from '../geschichten-wolke/geschichten-wolke';

/** 02 Geschichten: die Geschichten-Wolke */
@Component({
  selector: 'app-geschichten',
  imports: [GeschichtenWolke],
  templateUrl: './geschichten.html',
  styleUrl: './geschichten.scss',
})
export class Geschichten {
  readonly hell = input(false);
}
