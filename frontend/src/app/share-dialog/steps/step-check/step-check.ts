import { Component, inject } from '@angular/core';
import { ShareForm, MIN_CHARS, MAX_CHARS } from '../../share-form';

/** Schritt 3: Text pruefen und anonymisieren, auf Wunsch hier selbst aendern */
@Component({
  selector: 'app-step-check',
  templateUrl: './step-check.html',
  styleUrl: './step-check.scss',
})
export class StepCheck {
  protected readonly form = inject(ShareForm);

  protected readonly minChars = MIN_CHARS;
  protected readonly maxChars = MAX_CHARS;
}
