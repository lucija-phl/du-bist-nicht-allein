import { Component, inject } from '@angular/core';
import { ShareForm } from '../../share-form';
import { OptionsMissing } from '../../options-missing/options-missing';

/** Schritt 7: Hilfe, die die Person genutzt hat */
@Component({
  selector: 'app-step-help-used',
  imports: [OptionsMissing],
  templateUrl: './step-help-used.html',
  styleUrl: './step-help-used.scss',
})
export class StepHelpUsed {
  protected readonly form = inject(ShareForm);
}
