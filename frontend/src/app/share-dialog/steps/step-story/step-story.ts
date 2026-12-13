import { Component, inject } from '@angular/core';
import { ShareForm, MIN_CHARS, MAX_CHARS } from '../../share-form';

/** Schritt 2: Geschichte erzaehlen */
@Component({
  selector: 'app-step-story',
  templateUrl: './step-story.html',
  styleUrl: './step-story.scss',
})
export class StepStory {
  protected readonly form = inject(ShareForm);

  protected readonly minChars = MIN_CHARS;
  protected readonly maxChars = MAX_CHARS;
}
