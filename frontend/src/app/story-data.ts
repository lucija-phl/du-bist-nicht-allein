/**
 * Oberkategorien (Gewaltformen) der Wolke, gleiche Namen wie in der Datenbank, mit Farbcode und Beispieldaten.
 * Unterkategorien (z. B. "Beleidigung" unter "Cybermobbing") haben keine eigene Farbe:
 * ein Punkt ist immer in der Farbe seiner Oberkategorie.
 * Die echten Geschichten kommen aus dem Backend (story-cloud.ts). Die Beispiele werden nur
 * gezeigt, wenn das Backend nicht erreichbar ist, und sind dann als Beispiel gekennzeichnet.
 */

import { CloudPoint } from './api';

export interface Story {
  id: number;
  /** Oberkategorie, in deren Farbe der Punkt liegt (oeffentlicher Name) */
  category: string;
  /** Unterkategorien der Geschichte, z. B. ["Beleidigung"] (bei Beispielen leer) */
  subcategories: string[];
  /** kurze Zusatzinfo, z. B. das Datum */
  context: string;
  /** nur bei Beispielen gefuellt; echte Texte werden erst beim Oeffnen geladen */
  text: string;
  /** Inhaltswarnung: der Text ist erst verdeckt */
  warning?: string;
  /** true = erfundenes Beispiel (Backend nicht erreichbar) */
  example: boolean;
}

export interface CloudCategory {
  /** genau wie in der Datenbank (Tabelle category, Oberkategorie) */
  name: string;
  /**
   * Farbe je Modus; null = "Sonstige", je nach Modus schwarz oder creme (#FFF8E7).
   * Gewaehlt aus einer auf Farbsehschwaechen geprueften Palette (dataviz-Validator), je eigene Stufe fuer
   * hellen und dunklen Hintergrund. Schwaechstes Paar ist Blau/Violett: deshalb liegen diese
   * Cluster weit auseinander und im gemischten Cluster gegenueber.
   */
  light: string | null;
  dark: string | null;
  /** Position im Cluster relativ zur Mitte (px, Desktop-Massstab) */
  x: number;
  y: number;
  z: number;
  /** Beispieltext fuer den Fall, dass das Backend nicht erreichbar ist */
  example: string;
  /** Inhaltswarnung fuer Geschichten dieser Oberkategorie */
  warning?: string;
}

/** Die 6 Oberkategorien und "Sonstige" in der Reihenfolge der Datenbank */
export const CLOUD_CATEGORIES: CloudCategory[] = [
  {
    name: 'Cybermobbing', light: '#257de0', dark: '#338ced', x: -290, y: 160, z: -60,
    example: 'In einer Klassengruppe wurden über Wochen Witze über mich gemacht. Irgendwann habe ich mich nicht mehr getraut, aufs Handy zu schauen. Eine Vertrauenslehrerin hat mir zugehört.',
  },
  {
    name: 'Hatespeech', light: '#ec4647', dark: '#eb6263', x: -400, y: -30, z: 40,
    example: 'Nach einem öffentlichen Beitrag kamen viele abwertende Kommentare. Ich habe lange gezögert, darüber zu sprechen. Erst im Gespräch mit anderen habe ich gemerkt, dass ich nicht allein war.',
  },
  {
    name: 'Cyberstalking', light: '#f2a600', dark: '#d28e05', x: -10, y: -90, z: -40,
    example: 'Selbst nachdem ich mein Profil privat gestellt hatte, tauchten immer wieder neue Konten auf. Eine Freundin hat mir geholfen, die Nachrichten zu dokumentieren.',
  },
  {
    name: 'Datenmissbrauch', light: '#6a4ce2', dark: '#9887ef', x: 380, y: 0, z: 20,
    example: 'Persönliche Informationen über mich wurden in einem Forum veröffentlicht. Ich wollte erst einmal wissen, was ich sichern und wo ich es melden kann.',
  },
  {
    name: 'Bildmissbrauch', light: '#008a17', dark: '#0aac23', x: 150, y: 150, z: 60,
    warning: 'Bildbasierte Gewalt',
    example: 'Ein persönliches Bild wurde ohne mein Einverständnis weitergegeben. Eine Beratungsstelle hat mir geholfen, die nächsten Schritte in Ruhe zu sortieren.',
  },
  {
    name: 'Sexualisierte Gewalt', light: '#00b894', dark: '#00a888', x: -200, y: -170, z: 80,
    warning: 'Sexualisierte Gewalt',
    example: 'Jemand drohte, private Bilder von mir zu verbreiten, wenn ich nicht zahle. Ich habe nicht gezahlt und mir Hilfe geholt.',
  },
  {
    name: 'Sonstige', light: null, dark: null, x: 200, y: -170, z: -80,
    example: 'Unter meinem Namen wurde ein Profil angelegt, das Freund*innen angeschrieben hat. Es hat gedauert, bis die Plattform reagiert hat.',
  },
];

/** Genauere Inhaltswarnungen fuer einzelne Unterkategorien (gehen vor der Warnung der Oberkategorie) */
const SUBCATEGORY_WARNINGS: Record<string, string> = {
  Sextortion: 'Erpressung mit intimen Bildern',
  Cybergrooming: 'Sexualisierte Gewalt gegen Kinder und Jugendliche',
  Doxxing: 'Doxxing',
};

/** Farbe einer Oberkategorie als "r,g,b" (fuer das Canvas) */
export function categoryRgb(name: string, light: boolean): string {
  const c = CLOUD_CATEGORIES.find((cat) => cat.name === name);
  const hex = (light ? c?.light : c?.dark) ?? (light ? '#000000' : '#FFF8E7');
  const n = parseInt(hex.slice(1), 16);
  return `${(n >> 16) & 255},${(n >> 8) & 255},${n & 255}`;
}

/** Farbe einer Oberkategorie als CSS-Wert */
export function categoryColor(name: string, light: boolean): string {
  return `rgb(${categoryRgb(name, light)})`;
}

/** Inhaltswarnung: erst die der Unterkategorie, sonst die der Oberkategorie (oder undefined) */
export function categoryWarning(name: string, subcategories: string[] = []): string | undefined {
  const sub = subcategories.find((s) => SUBCATEGORY_WARNINGS[s]);
  return sub ? SUBCATEGORY_WARNINGS[sub] : CLOUD_CATEGORIES.find((c) => c.name === name)?.warning;
}

/** Datum aus dem Backend (YYYY-MM-DD) deutsch anzeigen */
export function formatDate(iso: string): string {
  const [y, m, d] = iso.split('-');
  return `${d}.${m}.${y}`;
}

/**
 * Macht aus den Punkten des Backends Punkte fuer die Wolke: einen pro Oberkategorie.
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
      subcategories: p.subcategories ?? [],
      context: `geteilt am ${formatDate(p.created_on)}`,
      text: '',
      warning: categoryWarning(category, p.subcategories ?? []),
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
      subcategories: [],
      context: PLATFORMS[(i + ci) % PLATFORMS.length],
      text: c.example,
      warning: c.warning,
      example: true,
    })),
  );
}
