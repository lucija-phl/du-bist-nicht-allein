import { Component, inject } from '@angular/core';
import { ShareForm } from '../../share-form';

/** Nach dem Absenden: passende Hilfsangebote */
@Component({
  selector: 'app-step-help-offers',
  templateUrl: './step-help-offers.html',
  styleUrl: './step-help-offers.scss',
})
export class StepHelpOffers {
  protected readonly form = inject(ShareForm);
}
