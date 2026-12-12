import { Component, ElementRef, ViewChild, output, signal } from '@angular/core';

/**
 * Popup with the full code of conduct.
 * Opened from the footer, the "About" section and the share dialog. When opened from the
 * share dialog, it lies on top of it, so the form stays open and keeps its state.
 */
@Component({
  selector: 'app-code-of-conduct-dialog',
  templateUrl: './code-of-conduct-dialog.html',
  styleUrl: './code-of-conduct-dialog.scss',
  host: { '(document:keydown.escape)': 'onEscape()' },
})
export class CodeOfConductDialog {
  /** Emitted when the "Gelesen" (read) button is clicked (only offered from the share dialog) */
  readonly confirmed = output<void>();

  readonly isOpen = signal(false);
  /** Opened from the share dialog: offers the "Gelesen" button */
  protected readonly fromForm = signal(false);

  @ViewChild('closeButton') private closeButtonRef?: ElementRef<HTMLButtonElement>;
  /** Element that had focus before opening; gets it back after closing */
  private previousFocus: HTMLElement | null = null;

  protected readonly principles = [
    {
      title: 'Schutz der Privatsphäre und personenbezogener Daten',
      text: 'Der eingereichte Text darf keine personenbezogenen Daten Dritter enthalten oder offenlegen. Dazu zählen insbesondere vollständige Namen, Adressen, Telefonnummern, E-Mail-Adressen, persönliche Social-Media-Profile sowie sonstige Informationen, durch die Personen direkt oder indirekt identifizierbar werden können. Die Privatsphäre und informationelle Selbstbestimmung aller Personen sind zu respektieren. Die Veröffentlichung persönlicher Informationen ohne ausdrückliche Zustimmung der betroffenen Personen ist nicht zulässig.',
    },
    {
      title: 'Keine Diskriminierung',
      text: 'Der Text darf keine rassistischen, antisemitischen, antimuslimischen, sexistischen, misogynen, queerfeindlichen, transfeindlichen, ableistischen, klassistischen, adultistischen oder anderweitig diskriminierenden Inhalte, Aussagen oder Darstellungen enthalten.',
    },
    {
      title: 'Intersektionalität',
      text: 'Achte darauf, unterschiedliche Lebensrealitäten, Erfahrungen und gesellschaftliche Positionierungen mitzudenken. Vermeide Verallgemeinerungen, stereotype Zuschreibungen und die Reproduktion gesellschaftlicher Macht- und Unterdrückungsverhältnisse.',
    },
    {
      title: 'Inklusive Sprache',
      text: 'Bemühe dich um eine diskriminierungssensible, gendergerechte und möglichst barrierearme Sprache. Respektiere unterschiedliche Geschlechtsidentitäten, Lebensweisen und Selbstbezeichnungen.',
    },
    {
      title: 'Respekt und Wertschätzung',
      text: 'Verzichte auf abwertende, beleidigende, herabwürdigende, entmenschlichende oder gewaltverherrlichende Formulierungen sowie auf persönliche Angriffe und Grenzüberschreitungen.',
    },
    {
      title: 'Verantwortungsvoller Umgang mit Erfahrungen',
      text: 'Vermeide es, Erfahrungen marginalisierter Personen zu vereinnahmen, zu instrumentalisieren oder ohne entsprechende Einordnung für eigene Argumentationen zu nutzen. Achte auf einen sensiblen Umgang mit persönlichen Geschichten und Erfahrungen.',
    },
    {
      title: 'Kritische Selbstreflexion',
      text: 'Sei dir bewusst, dass Sprache niemals neutral ist und gesellschaftliche Machtverhältnisse reproduzieren kann. Hinterfrage eigene Privilegien, Perspektiven und mögliche blinde Flecken.',
    },
  ];

  /** Opens the popup; fromForm = opened from the share dialog */
  open(fromForm = false): void {
    this.previousFocus = document.activeElement as HTMLElement | null;
    this.fromForm.set(fromForm);
    this.isOpen.set(true);
    // move focus into the popup, so keyboard and screen readers follow
    setTimeout(() => this.closeButtonRef?.nativeElement.focus());
  }

  protected close(): void {
    this.isOpen.set(false);
    this.previousFocus?.focus();
  }

  protected confirm(): void {
    this.confirmed.emit();
    this.close();
  }

  protected onEscape(): void {
    if (this.isOpen()) {
      this.close();
    }
  }
}
