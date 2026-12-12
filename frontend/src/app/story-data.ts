/**
 * Categories, color code and placeholder data for the stories.
 * As long as the backend does not deliver stories yet, 250 entries are generated.
 * The texts are examples and are marked as such in the UI.
 */

export type ColorCode = 'deepfakes' | 'sexualized' | 'bullying' | 'hatespeech' | 'stalking' | 'doxxing' | 'other';

export interface Story {
  id: number;
  category: string;
  context: string;
  text: string;
  /** Content warning: the text is hidden at first */
  warning?: string;
}

export interface CloudCategory {
  name: string;
  colorCode: ColorCode;
  /** Color as hex; null = "Sonstiges" (other), black or white depending on the mode */
  hex: string | null;
  count: number;
  /** Position in the cluster relative to the center (px, desktop scale) */
  x: number;
  y: number;
  z: number;
  example: string;
  warning?: string;
}

/** The 7 categories in the given order */
export const CLOUD_CATEGORIES: CloudCategory[] = [
  {
    name: 'Deep Fakes', colorCode: 'deepfakes', hex: '#B01493', count: 13, x: -200, y: -170, z: 80,
    example: 'Jemand hat ein bearbeitetes Video mit meinem Gesicht verbreitet. Es fühlte sich an, als hätte ich keine Kontrolle mehr darüber, wer ich im Netz bin.',
  },
  {
    name: 'Sexualisierte Gewalt', colorCode: 'sexualized', hex: '#D11727', count: 56, x: 380, y: 0, z: 20,
    warning: 'Sexualisierte Gewalt',
    example: 'Ein persönliches Bild wurde ohne mein Einverständnis weitergegeben. Eine Beratungsstelle hat mir geholfen, die nächsten Schritte in Ruhe zu sortieren.',
  },
  {
    name: 'Cyber-Mobbing', colorCode: 'bullying', hex: '#3BD18A', count: 45, x: -290, y: 160, z: -60,
    example: 'In einer Klassengruppe wurden über Wochen Witze über mich gemacht. Irgendwann habe ich mich nicht mehr getraut, aufs Handy zu schauen. Eine Vertrauenslehrerin hat mir zugehört.',
  },
  {
    name: 'Hatespeech', colorCode: 'hatespeech', hex: '#31F5ED', count: 55, x: -400, y: -30, z: 40,
    example: 'Nach einem öffentlichen Beitrag kamen viele abwertende Kommentare. Ich habe lange gezögert, darüber zu sprechen. Erst im Gespräch mit anderen habe ich gemerkt, dass ich nicht allein war.',
  },
  {
    name: 'Cyber Stalking', colorCode: 'stalking', hex: '#ADFE38', count: 38, x: -10, y: -90, z: -40,
    example: 'Selbst nachdem ich mein Profil privat gestellt hatte, tauchten immer wieder neue Konten auf. Eine Freundin hat mir geholfen, die Nachrichten zu dokumentieren.',
  },
  {
    name: 'Doxxing', colorCode: 'doxxing', hex: '#267011', count: 20, x: 110, y: 130, z: 60,
    warning: 'Doxxing',
    example: 'Persönliche Informationen über mich wurden in einem Forum veröffentlicht. Ich wollte erst einmal wissen, was ich sichern und wo ich es melden kann.',
  },
  {
    name: 'Sonstiges', colorCode: 'other', hex: null, count: 23, x: 200, y: -170, z: -80,
    example: 'Unter meinem Namen wurde ein Profil angelegt, das Freund*innen angeschrieben hat. Es hat gedauert, bis die Plattform reagiert hat.',
  },
];

/** Color of a category as "r,g,b" (for the canvas) */
export function categoryRgb(name: string, light: boolean): string {
  const hex = CLOUD_CATEGORIES.find((c) => c.name === name)?.hex ?? (light ? '#000000' : '#FFFFFF');
  const n = parseInt(hex.slice(1), 16);
  return `${(n >> 16) & 255},${(n >> 8) & 255},${n & 255}`;
}

/** Color of a category as a CSS value */
export function categoryColor(name: string, light: boolean): string {
  return `rgb(${categoryRgb(name, light)})`;
}

const PLATFORMS = ['Instagram', 'Messenger', 'TikTok', 'Forum', 'Kommentarspalte', 'Gaming', 'E-Mail', 'Dating-App'];
const DURATIONS = ['einmalig', 'mehrere Tage', 'mehrere Wochen', 'mehrere Monate', 'über ein Jahr'];

/** Generates the placeholder stories (deterministic, so the page stays stable) */
export function generateStories(): Story[] {
  const stories: Story[] = [];
  let id = 0;
  CLOUD_CATEGORIES.forEach((c, ci) => {
    for (let i = 0; i < c.count; i++) {
      stories.push({
        id: id++,
        category: c.name,
        context: `${PLATFORMS[(i * 3 + ci) % PLATFORMS.length]} · ${DURATIONS[(i + ci * 2) % DURATIONS.length]}`,
        text: c.example,
        warning: c.warning,
      });
    }
  });
  return stories;
}
