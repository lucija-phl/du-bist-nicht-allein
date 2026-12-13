import { Component, inject } from '@angular/core';
import { SECTIONS, ShareForm } from '../share-form';

/** Leiste oben im Dialog: Abschnitte mit Fortschritt, erreichbare lassen sich anklicken */
@Component({
  selector: 'app-share-stepper',
  templateUrl: './share-stepper.html',
  styleUrl: './share-stepper.scss',
})
export class ShareStepper {
  protected readonly form = inject(ShareForm);
  protected readonly sections = SECTIONS;
}
