import { Component, inject } from '@angular/core';
import { ShareForm } from '../../share-form';
import { OptionsMissing } from '../../options-missing/options-missing';

/** Schritt 6: Wann und wie oft */
@Component({
  selector: 'app-step-timing',
  imports: [OptionsMissing],
  templateUrl: './step-timing.html',
  styleUrl: './step-timing.scss',
})
export class StepTiming {
  protected readonly form = inject(ShareForm);
}
