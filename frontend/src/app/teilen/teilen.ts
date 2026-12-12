import { Component, output } from '@angular/core';

/** 03 Teilen: öffnet den Dialog „Geschichte teilen“ */
@Component({
  selector: 'app-teilen',
  templateUrl: './teilen.html',
  styleUrl: './teilen.scss',
})
export class Teilen {
  readonly geschichteTeilen = output<void>();
}
