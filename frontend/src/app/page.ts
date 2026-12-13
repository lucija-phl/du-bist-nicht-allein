/** Gemeinsame Hilfsfunktionen fuer alle Abschnitte der Seite */

/** Ziel des Links "Verlassen": wechselt schnell auf eine unauffaellige Seite */
export const EXIT_URL = 'https://www.google.de';

/**
 * Seite sofort verlassen (2x Escape). replace statt Link: "Zurueck" im Browser fuehrt
 * dann nicht auf unsere Seite. Als Objekt, damit Tests den Wechsel abfangen koennen.
 */
export const quickExit = {
  leave(): void {
    window.location.replace(EXIT_URL);
  },
};

/** Scrollt weich zum Abschnitt mit dieser id */
export function scrollToSection(id: string): void {
  document.getElementById(id)?.scrollIntoView({ behavior: 'smooth' });
}
