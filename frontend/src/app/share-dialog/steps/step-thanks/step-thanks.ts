import { Component, inject } from '@angular/core';
import { ShareForm } from '../../share-form';

/** Nach dem Absenden: Danke und Loesch-Code */
@Component({
  selector: 'app-step-thanks',
  templateUrl: './step-thanks.html',
  styleUrl: './step-thanks.scss',
})
export class StepThanks {
  protected readonly form = inject(ShareForm);
}
