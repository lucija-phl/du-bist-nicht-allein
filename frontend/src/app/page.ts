/** Gemeinsame Hilfsfunktionen fuer alle Abschnitte der Seite */

/** Ziel des Links "Verlassen": wechselt schnell auf eine unauffaellige Seite */
export const EXIT_URL = 'https://www.google.de';

/** Scrollt weich zum Abschnitt mit dieser id */
export function scrollToSection(id: string): void {
  document.getElementById(id)?.scrollIntoView({ behavior: 'smooth' });
}
