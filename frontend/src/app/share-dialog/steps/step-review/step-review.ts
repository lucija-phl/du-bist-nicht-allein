import { Component, inject } from '@angular/core';
import { ShareForm } from '../../share-form';

/** Schritt 9: alles nochmal lesen, von hier zum Aendern springen, absenden */
@Component({
  selector: 'app-step-review',
  templateUrl: './step-review.html',
  styleUrl: './step-review.scss',
})
export class StepReview {
  protected readonly form = inject(ShareForm);
}
