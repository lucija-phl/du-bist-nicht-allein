import { Component, inject, output, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { Api } from '../api';

/** Ergebnis beim Loeschen mit dem Loesch-Code */
type DeleteState = 'idle' | 'confirm' | 'busy' | 'deleted' | 'not-found' | 'failed';

/** 03 Share: opens the "Geschichte teilen" (share story) dialog; Geschichte per Loesch-Code loeschen */
@Component({
  selector: 'app-share',
  templateUrl: './share.html',
  styleUrl: './share.scss',
})
export class Share {
  readonly shareStory = output<void>();
  private readonly api = inject(Api);

  protected readonly deleteOpen = signal(false);
  protected readonly deleteCode = signal('');
  protected readonly deleteState = signal<DeleteState>('idle');

  protected setCode(value: string): void {
    this.deleteCode.set(value);
    this.deleteState.set('idle');
  }

  /** Erster Klick fragt nach (Loeschen ist endgueltig), zweiter loescht */
  protected deleteStory(): void {
    if (!this.deleteCode().trim()) return;
    if (this.deleteState() !== 'confirm') {
      this.deleteState.set('confirm');
      return;
    }
    this.deleteState.set('busy');
    this.api.deleteStory(this.deleteCode().trim()).subscribe({
      next: () => {
        this.deleteState.set('deleted');
        this.deleteCode.set('');
      },
      error: (e: HttpErrorResponse) => this.deleteState.set(e.status === 404 ? 'not-found' : 'failed'),
    });
  }
}
