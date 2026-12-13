/**
 * Kategorien der Wolke (gleiche Namen wie in der Datenbank), Farbcode und Beispieldaten.
 * Die echten Geschichten kommen aus dem Backend (story-cloud.ts). Die Beispiele werden nur
 * gezeigt, wenn das Backend nicht erreichbar ist, und sind dann als Beispiel gekennzeichnet.
 */

import { CloudPoint } from './api';

export interface Story {
  id: number;
  /** Kategorie, in deren Wolke der Punkt liegt (oeffentlicher Name) */
  category: string;
  /** kurze Zusatzinfo fuer die Liste, z. B. das Datum */
  context: string;
  /** nur bei Beispielen gefuellt; echte Texte werden erst beim Oeffnen geladen */
  text: string;
  /** Inhaltswarnung: der Text ist erst verdeckt */
  warning?: string;
  /** true = erfundenes Beispiel (Backend nicht erreichbar) */
  example: boolean;
}

export interface CloudCategory {
  /** genau wie in der Datenbank (Tabelle category) */
  name: string;
  /** Farbe als Hex; null = "Sonstige", je nach Modus schwarz oder weiss */
  hex: string | null;
  /** Position im Cluster relativ zur Mitte (px, Desktop-Massstab) */
  x: number;
  y: number;
  z: number;
  /** Beispieltext fuer den Fall, dass das Backend nicht erreichbar ist */
  example: string;
  /** Inhaltswarnung fuer Geschichten dieser Kategorie */
  warning?: string;
}

/** Die 7 Kategorien und "Sonstige" in der Reihenfolge der Datenbank */
export const CLOUD_CATEGORIES: CloudCategory[] = [
  {
    name: 'Cybermobbing', hex: '#3BD18A', x: -290, y: 160, z: -60,
    example: 'In einer Klassengruppe wurden über Wochen Witze über mich gemacht. Irgendwann habe ich mich nicht mehr getraut, aufs Handy zu schauen. Eine Vertrauenslehrerin hat mir zugehört.',
  },
  {
    name: 'Hassrede & Bedrohung', hex: '#31F5ED', x: -400, y: -30, z: 40,
    example: 'Nach einem öffentlichen Beitrag kamen viele abwertende Kommentare. Ich habe lange gezögert, darüber zu sprechen. Erst im Gespräch mit anderen habe ich gemerkt, dass ich nicht allein war.',
  },
  {
    name: 'Cyberstalking & Überwachung', hex: '#ADFE38', x: -10, y: -90, z: -40,
    example: 'Selbst nachdem ich mein Profil privat gestellt hatte, tauchten immer wieder neue Konten auf. Eine Freundin hat mir geholfen, die Nachrichten zu dokumentieren.',
  },
  {
    name: 'Bildbasierte sexualisierte Gewalt', hex: '#D11727', x: 380, y: 0, z: 20,
    warning: 'Sexualisierte Gewalt',
    example: 'Ein persönliches Bild wurde ohne mein Einverständnis weitergegeben. Eine Beratungsstelle hat mir geholfen, die nächsten Schritte in Ruhe zu sortieren.',
  },
  {
    name: 'Sextortion', hex: '#B01493', x: -200, y: -170, z: 80,
    warning: 'Erpressung mit intimen Bildern',
    example: 'Jemand drohte, private Bilder von mir zu verbreiten, wenn ich nicht zahle. Ich habe nicht gezahlt und mir Hilfe geholt.',
  },
  {
    name: 'Cybergrooming', hex: '#FF8A3D', x: 300, y: 170, z: -20,
    warning: 'Sexualisierte Gewalt gegen Kinder und Jugendliche',
    example: 'Ein Erwachsener hat sich in einem Spiel als gleichaltrig ausgegeben und wollte, dass ich ihm Bilder schicke. Meine Eltern haben mir geholfen, den Kontakt abzubrechen.',
  },
  {
    name: 'Doxxing & Identitätsmissbrauch', hex: '#267011', x: 110, y: 130, z: 60,
    warning: 'Doxxing',
    example: 'Persönliche Informationen über mich wurden in einem Forum veröffentlicht. Ich wollte erst einmal wissen, was ich sichern und wo ich es melden kann.',
  },
  {
    name: 'Sonstige', hex: null, x: 200, y: -170, z: -80,
    example: 'Unter meinem Namen wurde ein Profil angelegt, das Freund*innen angeschrieben hat. Es hat gedauert, bis die Plattform reagiert hat.',
  },
];

/** Farbe einer Kategorie als "r,g,b" (fuer das Canvas) */
export function categoryRgb(name: string, light: boolean): string {
  const hex = CLOUD_CATEGORIES.find((c) => c.name === name)?.hex ?? (light ? '#000000' : '#FFFFFF');
  const n = parseInt(hex.slice(1), 16);
  return `${(n >> 16) & 255},${(n >> 8) & 255},${n & 255}`;
}

/** Farbe einer Kategorie als CSS-Wert */
export function categoryColor(name: string, light: boolean): string {
  return `rgb(${categoryRgb(name, light)})`;
}

/** Inhaltswarnung einer Kategorie (oder undefined) */
export function categoryWarning(name: string): string | undefined {
  return CLOUD_CATEGORIES.find((c) => c.name === name)?.warning;
}

/** Datum aus dem Backend (YYYY-MM-DD) deutsch anzeigen */
export function formatDate(iso: string): string {
  const [y, m, d] = iso.split('-');
  return `${d}.${m}.${y}`;
}

/**
 * Macht aus den Punkten des Backends Punkte fuer die Wolke: einen pro Kategorie.
 * So stimmen Wolke, Kategorie-Filter und Statistik ueberein.
 */
export function storiesFromApi(points: CloudPoint[]): Story[] {
  const known = new Set(CLOUD_CATEGORIES.map((c) => c.name));
  return points.flatMap((p) => {
    // unbekannte Namen (sollte es nicht geben) landen bei "Sonstige"
    const categories = [...new Set(p.categories.map((c) => (known.has(c) ? c : 'Sonstige')))];
    return (categories.length ? categories : ['Sonstige']).map((category) => ({
      id: p.id,
      category,
      context: `geteilt am ${formatDate(p.created_on)}`,
      text: '',
      warning: categoryWarning(category),
      example: false,
    }));
  });
}

const EXAMPLES_PER_CATEGORY = 6;
const PLATFORMS = ['Instagram', 'WhatsApp', 'TikTok', 'Discord', 'Snapchat', 'Online Spiele'];

/** Beispielgeschichten, wenn das Backend nicht erreichbar ist (fest, damit die Seite ruhig bleibt) */
export function generateStories(): Story[] {
  let id = 0;
  return CLOUD_CATEGORIES.flatMap((c, ci) =>
    Array.from({ length: EXAMPLES_PER_CATEGORY }, (_, i) => ({
      id: id++,
      category: c.name,
      context: PLATFORMS[(i + ci) % PLATFORMS.length],
      text: c.example,
      warning: c.warning,
      example: true,
    })),
  );
}
