import { Component, inject, input } from '@angular/core';
import { OfferCard } from '../../../help/offer-card/offer-card';
import { ShareForm } from '../../share-form';

/** Nach dem Absenden: passende Hilfsangebote (zu den Kategorien der Geschichte) als Karten */
@Component({
  selector: 'app-step-help-offers',
  templateUrl: './step-help-offers.html',
  styleUrl: './step-help-offers.scss',
  imports: [OfferCard],
})
export class StepHelpOffers {
  readonly light = input(false);
  protected readonly form = inject(ShareForm);
}
