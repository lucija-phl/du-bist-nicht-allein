/**
 * Kategorien, Farbcode und Platzhalterdaten für die Geschichten.
 * Solange das Backend noch keine Geschichten liefert, werden 250 Einträge erzeugt.
 * Die Texte sind Beispiele und in der Oberfläche als solche gekennzeichnet.
 */

export type Farbcode = 'deepfakes' | 'sexualisiert' | 'mobbing' | 'hatespeech' | 'stalking' | 'doxxing' | 'sonstiges';

export interface Geschichte {
  id: number;
  kategorie: string;
  kontext: string;
  text: string;
  /** Inhaltswarnung: Text ist zuerst verdeckt */
  warnung?: string;
}

export interface WolkenKategorie {
  name: string;
  farbcode: Farbcode;
  /** Farbe als Hex; null = „Sonstiges“, schwarz bzw. weiß je nach Modus */
  hex: string | null;
  anzahl: number;
  /** Lage im Cluster relativ zur Mitte (px, Desktop-Maßstab) */
  x: number;
  y: number;
  z: number;
  beispiel: string;
  warnung?: string;
}

/** Die 7 Kategorien in der vorgegebenen Reihenfolge */
export const WOLKEN_KATEGORIEN: WolkenKategorie[] = [
  {
    name: 'Deep Fakes', farbcode: 'deepfakes', hex: '#B01493', anzahl: 13, x: -200, y: -170, z: 80,
    beispiel: 'Jemand hat ein bearbeitetes Video mit meinem Gesicht verbreitet. Es fühlte sich an, als hätte ich keine Kontrolle mehr darüber, wer ich im Netz bin.',
  },
  {
    name: 'Sexualisierte Gewalt', farbcode: 'sexualisiert', hex: '#D11727', anzahl: 56, x: 380, y: 0, z: 20,
    warnung: 'Sexualisierte Gewalt',
    beispiel: 'Ein persönliches Bild wurde ohne mein Einverständnis weitergegeben. Eine Beratungsstelle hat mir geholfen, die nächsten Schritte in Ruhe zu sortieren.',
  },
  {
    name: 'Cyber-Mobbing', farbcode: 'mobbing', hex: '#3BD18A', anzahl: 45, x: -290, y: 160, z: -60,
    beispiel: 'In einer Klassengruppe wurden über Wochen Witze über mich gemacht. Irgendwann habe ich mich nicht mehr getraut, aufs Handy zu schauen. Eine Vertrauenslehrerin hat mir zugehört.',
  },
  {
    name: 'Hatespeech', farbcode: 'hatespeech', hex: '#31F5ED', anzahl: 55, x: -400, y: -30, z: 40,
    beispiel: 'Nach einem öffentlichen Beitrag kamen viele abwertende Kommentare. Ich habe lange gezögert, darüber zu sprechen. Erst im Gespräch mit anderen habe ich gemerkt, dass ich nicht allein war.',
  },
  {
    name: 'Cyber Stalking', farbcode: 'stalking', hex: '#ADFE38', anzahl: 38, x: -10, y: -90, z: -40,
    beispiel: 'Selbst nachdem ich mein Profil privat gestellt hatte, tauchten immer wieder neue Konten auf. Eine Freundin hat mir geholfen, die Nachrichten zu dokumentieren.',
  },
  {
    name: 'Doxxing', farbcode: 'doxxing', hex: '#267011', anzahl: 20, x: 110, y: 130, z: 60,
    warnung: 'Doxxing',
    beispiel: 'Persönliche Informationen über mich wurden in einem Forum veröffentlicht. Ich wollte erst einmal wissen, was ich sichern und wo ich es melden kann.',
  },
  {
    name: 'Sonstiges', farbcode: 'sonstiges', hex: null, anzahl: 23, x: 200, y: -170, z: -80,
    beispiel: 'Unter meinem Namen wurde ein Profil angelegt, das Freund*innen angeschrieben hat. Es hat gedauert, bis die Plattform reagiert hat.',
  },
];

/** Farbe einer Kategorie als "r,g,b" (für das Canvas) */
export function kategorieRgb(name: string, hell: boolean): string {
  const hex = WOLKEN_KATEGORIEN.find((k) => k.name === name)?.hex ?? (hell ? '#000000' : '#FFFFFF');
  const n = parseInt(hex.slice(1), 16);
  return `${(n >> 16) & 255},${(n >> 8) & 255},${n & 255}`;
}

/** Farbe einer Kategorie als CSS-Wert */
export function kategorieFarbe(name: string, hell: boolean): string {
  return `rgb(${kategorieRgb(name, hell)})`;
}

const PLATTFORMEN = ['Instagram', 'Messenger', 'TikTok', 'Forum', 'Kommentarspalte', 'Gaming', 'E-Mail', 'Dating-App'];
const DAUER = ['einmalig', 'mehrere Tage', 'mehrere Wochen', 'mehrere Monate', 'über ein Jahr'];

/** Erzeugt die Platzhalter-Geschichten (deterministisch, damit die Seite stabil bleibt) */
export function geschichtenErzeugen(): Geschichte[] {
  const liste: Geschichte[] = [];
  let id = 0;
  WOLKEN_KATEGORIEN.forEach((k, ki) => {
    for (let i = 0; i < k.anzahl; i++) {
      liste.push({
        id: id++,
        kategorie: k.name,
        kontext: `${PLATTFORMEN[(i * 3 + ki) % PLATTFORMEN.length]} · ${DAUER[(i + ki * 2) % DAUER.length]}`,
        text: k.beispiel,
        warnung: k.warnung,
      });
    }
  });
  return liste;
}
