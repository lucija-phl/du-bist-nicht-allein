import { Component, computed, inject, input } from '@angular/core';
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

  /** "Cybermobbing und Hatespeech erleben auch andere Menschen." ("Sonstige" zaehlt nicht) */
  protected readonly intro = computed(() => {
    const names = (this.form.result()?.categories ?? []).filter((c) => c !== 'Sonstige');
    if (!names.length) return 'Was du erlebt hast, erleben auch andere Menschen.';
    const list = names.length === 1 ? names[0] : `${names.slice(0, -1).join(', ')} und ${names.at(-1)}`;
    return `${list} erleben auch andere Menschen.`;
  });
}
