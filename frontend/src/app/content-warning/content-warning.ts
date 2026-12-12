import { AfterViewInit, Component, ElementRef, OnDestroy, ViewChild, inject, signal } from '@angular/core';
import { AGE_GROUPS, AgeGroup, Visit } from '../visit';
import { EXIT_URL } from '../page';

/**
 * Content warning on entering the site (once per visit).
 * Covers the whole page; visitors confirm deliberately and give their age group.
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
    // the page behind must not scroll while the warning is shown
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
