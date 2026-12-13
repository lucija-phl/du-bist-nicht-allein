import { Component, inject, input, output, signal } from '@angular/core';
import { EXIT_URL } from '../page';
import { ShareForm } from './share-form';
import { ShareStepper } from './share-stepper/share-stepper';
import { StepStart } from './steps/step-start/step-start';
import { StepStory } from './steps/step-story/step-story';
import { StepCheck } from './steps/step-check/step-check';
import { StepAbout } from './steps/step-about/step-about';
import { StepIncident } from './steps/step-incident/step-incident';
import { StepTiming } from './steps/step-timing/step-timing';
import { StepHelpUsed } from './steps/step-help-used/step-help-used';
import { StepCategory } from './steps/step-category/step-category';
import { StepReview } from './steps/step-review/step-review';
import { StepThanks } from './steps/step-thanks/step-thanks';
import { StepHelpOffers } from './steps/step-help-offers/step-help-offers';

/**
 * Dialog "Geschichte teilen": Huelle mit Kopf, Leiste und Fussleiste.
 * Zustand und Ablauf stehen in ShareForm, jede Seite ist eine eigene Komponente unter steps/.
 */
@Component({
  selector: 'app-share-dialog',
  imports: [
    ShareStepper,
    StepStart,
    StepStory,
    StepCheck,
    StepAbout,
    StepIncident,
    StepTiming,
    StepHelpUsed,
    StepCategory,
    StepReview,
    StepThanks,
    StepHelpOffers,
  ],
  providers: [ShareForm],
  templateUrl: './share-dialog.html',
  styleUrl: './share-dialog.scss',
  host: { '(document:keydown.escape)': 'onEscape()' },
})
export class ShareDialog {
  readonly light = input(false);
  /** Ein anderes Popup (Code of Conduct) liegt darueber: Escape gilt dann dafuer */
  readonly covered = input(false);
  /** Bittet die Seite, den Code of Conduct ueber dem Dialog zu zeigen */
  readonly showCodeOfConduct = output<void>();

  protected readonly form = inject(ShareForm);
  protected readonly exitUrl = EXIT_URL;
  protected readonly isOpen = signal(false);

  /** Oeffnet den Dialog bei Schritt 1 (aus dem Abschnitt "Teilen") */
  open(): void {
    this.form.reset();
    this.isOpen.set(true);
    if (!this.form.options()) this.form.loadOptions();
  }

  /** Setzt das Haekchen "Ich habe den Code of Conduct gelesen" (nach "Gelesen" im Popup) */
  confirmConsent(): void {
    this.form.consent.set(true);
  }

  protected close(): void {
    this.isOpen.set(false);
  }

  protected onEscape(): void {
    if (this.isOpen() && !this.covered()) {
      this.close();
    }
  }
}
