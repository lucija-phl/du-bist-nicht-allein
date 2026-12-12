/** Shared helpers for all sections of the page */

/** Target of the "Verlassen" (leave) link: quickly switches to an innocuous site */
export const EXIT_URL = 'https://www.google.de';

/** Smoothly scrolls to the section with this id */
export function scrollToSection(id: string): void {
  document.getElementById(id)?.scrollIntoView({ behavior: 'smooth' });
}
