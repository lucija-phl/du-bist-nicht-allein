/**
 * Punktueller Leuchteffekt für die Partikel-Wolken.
 * Nur ein kleiner Teil der Punkte leuchtet und glimmt langsam auf und ab.
 */

/** Anteil der Punkte, die leuchten dürfen */
export const LEUCHT_ANTEIL = 0.05;

const sprites = new Map<string, HTMLCanvasElement>();

/** Weicher, radialer Schein in einer Farbe ("r,g,b"); wird je Farbe nur einmal erzeugt */
function sprite(rgb: string): HTMLCanvasElement {
  let c = sprites.get(rgb);
  if (!c) {
    c = document.createElement('canvas');
    c.width = c.height = 64;
    const ctx = c.getContext('2d')!;
    const verlauf = ctx.createRadialGradient(32, 32, 0, 32, 32, 32);
    verlauf.addColorStop(0, `rgba(${rgb},0.9)`);
    verlauf.addColorStop(0.25, `rgba(${rgb},0.35)`);
    verlauf.addColorStop(1, `rgba(${rgb},0)`);
    ctx.fillStyle = verlauf;
    ctx.fillRect(0, 0, 64, 64);
    sprites.set(rgb, c);
  }
  return c;
}

/**
 * Glimmen über die Zeit: meist aus, gelegentlich ein weiches Aufleuchten.
 * @param t Zeit in Sekunden, @param seed zufälliger Versatz je Punkt
 */
export function glimmen(t: number, seed: number): number {
  const welle = Math.sin(t * (0.5 + (seed % 0.4)) + seed * 7);
  return Math.pow(Math.max(0, welle), 3);
}

/** Zeichnet den Schein um einen Punkt (additiv, damit es wirklich leuchtet) */
export function leuchten(
  ctx: CanvasRenderingContext2D,
  x: number,
  y: number,
  radius: number,
  rgb: string,
  staerke: number,
  additiv = true,
): void {
  if (staerke <= 0.01) return;
  const vorher = ctx.globalCompositeOperation;
  // auf dunklem Grund additiv, auf hellem Grund normal überlagern
  ctx.globalCompositeOperation = additiv ? 'lighter' : 'source-over';
  ctx.globalAlpha = Math.min(1, staerke);
  ctx.drawImage(sprite(rgb), x - radius, y - radius, radius * 2, radius * 2);
  ctx.globalAlpha = 1;
  ctx.globalCompositeOperation = vorher;
}
