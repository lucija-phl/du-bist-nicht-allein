import { AfterViewInit, Component, ElementRef, OnDestroy, ViewChild, inject, signal } from '@angular/core';
import { AGE_GROUPS, AgeGroup, Visit } from '../visit';
import { EXIT_URL } from '../page';

/**
 * Inhaltswarnung beim Betreten der Seite (einmal pro Besuch).
 * Verdeckt die ganze Seite; Besuchende bestaetigen bewusst und geben ihre Altersgruppe an.
 */
@Component({
  selector: 'app-content-warning',
  templateUrl: './content-warning.html',
  styleUrl: './content-warning.scss',
})
export class ContentWarning implements AfterViewInit, OnDestroy {
  private readonly visit = inject(Visit);

  protected readonly ageGroups = AGE_GROUPS;
  protected readonly exitUrl = EXIT_URL;
  protected readonly ageGroup = signal<AgeGroup | null>(null);

  @ViewChild('dialog', { static: true }) private dialogRef!: ElementRef<HTMLElement>;
  private previousOverflow = '';

  ngAfterViewInit(): void {
    // die Seite dahinter darf nicht scrollen, solange die Warnung zu sehen ist
    this.previousOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    this.dialogRef.nativeElement.focus();
  }

  ngOnDestroy(): void {
    document.body.style.overflow = this.previousOverflow;
  }

  protected enter(): void {
    const ageGroup = this.ageGroup();
    if (ageGroup) {
      this.visit.confirm(ageGroup);
    }
  }
}
