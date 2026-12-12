import { Component, computed, input, output, signal } from '@angular/core';
import { CLOUD_CATEGORIES, categoryColor } from '../story-data';
import { EXIT_URL } from '../page';

/** "Geschichte teilen" (share story) dialog in five steps */
@Component({
  selector: 'app-share-dialog',
  templateUrl: './share-dialog.html',
  styleUrl: './share-dialog.scss',
  host: { '(document:keydown.escape)': 'onEscape()' },
})
export class ShareDialog {
  readonly light = input(false);
  /** Another popup (the code of conduct) lies on top: Escape is meant for that one */
  readonly covered = input(false);
  /** Asks the page to show the code of conduct on top of the dialog */
  readonly showCodeOfConduct = output<void>();

  protected readonly exitUrl = EXIT_URL;

  /** Categories for the dialog (shared data with the story cloud) */
  protected readonly categories = CLOUD_CATEGORIES;

  protected readonly isOpen = signal(false);
  protected readonly step = signal(1);
  protected readonly steps = 5;
  protected readonly consent = signal(false);
  protected readonly story = signal('');
  protected readonly maxChars = 2000;
  protected readonly selectedCategories = signal<ReadonlySet<string>>(new Set());
  protected readonly suggestions = ['Cyber Stalking', 'Doxxing'];
  protected readonly contextQuestions = [
    { question: 'Plattform', options: ['Social Media', 'Messenger', 'Gaming', 'Dating-Apps', 'E-Mail', 'Foren', 'Anderes'] },
    { question: 'Wann', options: ['In den letzten 4 Wochen', 'In diesem Jahr', 'Länger her'] },
    { question: 'Dauert es noch an?', options: ['Ja', 'Nein', 'Weiß nicht'] },
  ];
  protected readonly context = signal<Record<string, string>>({});
  protected readonly locationRedacted = signal(false);
  protected readonly submitted = signal(false);

  protected readonly firstCategory = computed(() => {
    const [first] = this.selectedCategories();
    return first ? this.categories.find((c) => c.name === first) : undefined;
  });

  /** Opens the dialog at step 1 (called from the "Share" section) */
  open(): void {
    this.step.set(1);
    this.submitted.set(false);
    this.isOpen.set(true);
  }

  /** Ticks "Ich habe den Code of Conduct gelesen" (after "Gelesen" in the code of conduct popup) */
  confirmConsent(): void {
    this.consent.set(true);
  }

  /** Color of a category according to the color code */
  protected color(category: string): string {
    return categoryColor(category, this.light());
  }

  protected close(): void {
    this.isOpen.set(false);
  }

  protected next(): void {
    if (this.step() < this.steps) {
      this.step.update((s) => s + 1);
    } else {
      this.submitted.set(true);
    }
  }

  protected back(): void {
    this.step.update((s) => Math.max(1, s - 1));
  }

  protected canContinue(): boolean {
    switch (this.step()) {
      case 1:
        return this.consent();
      case 2:
        return this.story().trim().length > 0;
      default:
        return true;
    }
  }

  protected insertExample(): void {
    this.story.set(
      'Seit ich meinen Standort in einer App geteilt habe, werde ich von einer früheren Bekanntschaft verfolgt. Die Nachrichten erreichen mich noch immer.',
    );
  }

  protected toggleCategory(name: string): void {
    this.selectedCategories.update((set) => {
      const updated = new Set(set);
      if (updated.has(name)) {
        updated.delete(name);
      } else {
        updated.add(name);
      }
      return updated;
    });
  }

  protected chooseContext(question: string, option: string): void {
    this.context.update((c) => ({ ...c, [question]: c[question] === option ? '' : option }));
  }

  protected onEscape(): void {
    if (this.isOpen() && !this.covered()) {
      this.close();
    }
  }
}
