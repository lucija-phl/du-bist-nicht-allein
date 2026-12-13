import { Component, inject } from '@angular/core';
import { ShareForm, MAX_PLATFORMS } from '../../share-form';
import { OptionsMissing } from '../../options-missing/options-missing';

/** Schritt 5: Was passiert ist (digital/analog, Plattformen, Taeter*innen) */
@Component({
  selector: 'app-step-incident',
  imports: [OptionsMissing],
  templateUrl: './step-incident.html',
  styleUrl: './step-incident.scss',
})
export class StepIncident {
  protected readonly form = inject(ShareForm);

  protected readonly maxPlatforms = MAX_PLATFORMS;
}
