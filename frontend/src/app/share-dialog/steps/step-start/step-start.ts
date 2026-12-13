import { Component, inject, output } from '@angular/core';
import { ShareForm } from '../../share-form';

/** Schritt 1: Einverstaendnis mit dem Code of Conduct */
@Component({
  selector: 'app-step-start',
  templateUrl: './step-start.html',
  styleUrl: './step-start.scss',
})
export class StepStart {
  protected readonly form = inject(ShareForm);

  /** Bittet den Dialog, den Code of Conduct zu zeigen */
  readonly showCodeOfConduct = output<void>();
}
