import { signal } from '@angular/core';

/** hoechstens so viele Schritte, damit auch lange Texte in etwa 4 Sekunden stehen */
const MAX_STEPS = 250;
const STEP_MS = 16;

/** Zeigt einen Text Buchstabe fuer Buchstabe (Geschichten-Karte in der Wolke und in der Liste). */
export class Typewriter {
  /** bisher sichtbarer Teil des Textes */
  readonly typed = signal('');
  private timer?: ReturnType<typeof setInterval>;
  private text = '';

  /** instant: true = ohne Animation (reduzierte Bewegung) */
  constructor(private readonly instant: () => boolean) {}

  /**
   * Text zeigen; from = so viele Zeichen stehen schon da (z. B. der Textanfang in der Liste),
   * getippt wird nur der Rest.
   */
  run(text: string | null, from = 0): void {
    this.stop();
    this.text = text ?? '';
    if (!text || this.instant()) {
      this.typed.set(this.text);
      return;
    }
    const step = Math.max(1, Math.ceil((text.length - from) / MAX_STEPS));
    let n = Math.max(0, Math.min(from, text.length));
    this.typed.set(text.slice(0, n));
    this.timer = setInterval(() => {
      n = Math.min(text.length, n + step);
      this.typed.set(text.slice(0, n));
      if (n >= text.length) this.stop();
    }, STEP_MS);
  }

  /** sofort ganz zeigen (Klick in den Text) */
  finish(): void {
    if (this.typed() === this.text) return;
    this.stop();
    this.typed.set(this.text);
  }

  stop(): void {
    clearInterval(this.timer);
    this.timer = undefined;
  }
}

/** Wuenscht sich die Person weniger Bewegung? */
export function prefersReducedMotion(): boolean {
  return (
    typeof window !== 'undefined' &&
    typeof window.matchMedia === 'function' &&
    window.matchMedia('(prefers-reduced-motion: reduce)').matches
  );
}
