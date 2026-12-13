import { Component, inject } from '@angular/core';
import { ShareForm } from '../../share-form';
import { OptionsMissing } from '../../options-missing/options-missing';

/** Schritt 4: Fragen zur Person (Geschlecht, Alter) */
@Component({
  selector: 'app-step-about',
  imports: [OptionsMissing],
  templateUrl: './step-about.html',
  styleUrl: './step-about.scss',
})
export class StepAbout {
  protected readonly form = inject(ShareForm);
}
