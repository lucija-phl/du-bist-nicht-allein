import { Component, HostListener, input, output, signal } from '@angular/core';
import { EXIT_URL, quickExit, scrollToSection } from '../page';

/** Ab dieser Scrollhoehe (px) darf der Header verschwinden */
const HIDE_AFTER = 120;
/** kleine Bewegungen ignorieren, damit der Header nicht zittert */
const SCROLL_TOLERANCE = 4;
/** zwei Escape innerhalb dieser Zeit (ms) verlassen die Seite */
const DOUBLE_ESCAPE_MS = 800;

/**
 * Fester Header in einer Zeile mit Navigation, Link "Verlassen" und Hell-/Dunkel-Schalter.
 * Verschwindet beim Runterscrollen und kommt beim Hochscrollen wieder. Solange er weg ist,
 * bleibt ein kleiner "Verlassen"-Knopf sichtbar; 2x Escape verlaesst die Seite immer.
 */
@Component({
  selector: 'app-header',
  templateUrl: './header.html',
  styleUrl: './header.scss',
})
export class Header {
  readonly light = input(false);
  readonly toggleMode = output<void>();

  protected readonly exitUrl = EXIT_URL;
  protected readonly scrollToSection = scrollToSection;

  /** true = Header ist nach oben weggeschoben */
  protected readonly hidden = signal(false);
  /** true = ganz oben auf der Seite (Header ohne Hintergrund) */
  protected readonly atTop = signal(true);
  private lastY = 0;
  private lastEscape = 0;

  @HostListener('window:scroll')
  protected onScroll(): void {
    const y = window.scrollY;
    this.atTop.set(y < SCROLL_TOLERANCE);
    if (Math.abs(y - this.lastY) < SCROLL_TOLERANCE) return;
    // runter (und schon etwas gescrollt): ausblenden; hoch oder ganz oben: einblenden
    this.hidden.set(y > this.lastY && y > HIDE_AFTER);
    this.lastY = y;
  }

  @HostListener('document:keydown.escape')
  protected onEscape(): void {
    const now = Date.now();
    if (now - this.lastEscape < DOUBLE_ESCAPE_MS) {
      quickExit.leave();
    }
    this.lastEscape = now;
  }
}
