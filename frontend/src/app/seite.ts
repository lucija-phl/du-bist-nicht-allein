/** Gemeinsames für alle Abschnitte der Seite */

/** Ziel des „Verlassen“-Links: führt schnell auf eine unverfängliche Seite */
export const AUSSTIEG_URL = 'https://www.google.de';

/** Scrollt weich zum Abschnitt mit dieser id */
export function scrollenZu(id: string): void {
  document.getElementById(id)?.scrollIntoView({ behavior: 'smooth' });
}
