import { Component, inject } from '@angular/core';
import { ShareForm } from '../share-form';

/** Hinweis in den Fragen-Schritten, solange die Auswahllisten laden oder wenn das fehlschlug */
@Component({
  selector: 'app-options-missing',
  templateUrl: './options-missing.html',
  styleUrl: './options-missing.scss',
})
export class OptionsMissing {
  protected readonly form = inject(ShareForm);
}
