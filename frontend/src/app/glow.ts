/**
 * Leuchteffekt fuer die Partikelwolken.
 * Nur ein kleiner Teil der Punkte leuchtet und blendet langsam ein und aus.
 */

/** Anteil der Punkte, die leuchten duerfen */
export const GLOW_SHARE = 0.05;

const sprites = new Map<string, HTMLCanvasElement>();

/** Weiches, rundes Leuchten in einer Farbe ("r,g,b"); wird pro Farbe nur einmal erzeugt */
function sprite(rgb: string): HTMLCanvasElement {
  let c = sprites.get(rgb);
  if (!c) {
    c = document.createElement('canvas');
    c.width = c.height = 64;
    const ctx = c.getContext('2d')!;
    const gradient = ctx.createRadialGradient(32, 32, 0, 32, 32, 32);
    gradient.addColorStop(0, `rgba(${rgb},0.9)`);
    gradient.addColorStop(0.25, `rgba(${rgb},0.35)`);
    gradient.addColorStop(1, `rgba(${rgb},0)`);
    ctx.fillStyle = gradient;
    ctx.fillRect(0, 0, 64, 64);
    sprites.set(rgb, c);
  }
  return c;
}

/**
 * Schimmern ueber die Zeit: meist aus, ab und zu ein sanftes Aufleuchten.
 * @param t Zeit in Sekunden, @param seed zufaelliger Versatz pro Punkt
 */
export function shimmer(t: number, seed: number): number {
  const wave = Math.sin(t * (0.5 + (seed % 0.4)) + seed * 7);
  return Math.pow(Math.max(0, wave), 3);
}

/** Zeichnet das Leuchten um einen Punkt (additiv, damit es wirklich strahlt) */
export function drawGlow(
  ctx: CanvasRenderingContext2D,
  x: number,
  y: number,
  radius: number,
  rgb: string,
  strength: number,
  additive = true,
): void {
  if (strength <= 0.01) return;
  const previous = ctx.globalCompositeOperation;
  // auf dunklem Hintergrund additiv, auf hellem normal ueberblenden
  ctx.globalCompositeOperation = additive ? 'lighter' : 'source-over';
  ctx.globalAlpha = Math.min(1, strength);
  ctx.drawImage(sprite(rgb), x - radius, y - radius, radius * 2, radius * 2);
  ctx.globalAlpha = 1;
  ctx.globalCompositeOperation = previous;
}
