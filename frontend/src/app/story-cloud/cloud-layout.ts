/**
 * Positionen der Cluster in der Wolke (Desktop-Massstab: px relativ zur Mitte, entworfen fuer 1240 px).
 */

import { CLOUD_CATEGORIES } from '../story-data';
import { categoryKey } from './cloud-groups';

export interface Point3 {
  x: number;
  y: number;
  z: number;
}

/** Feste Position einer Gewaltform (wie bisher), sonst null */
export function categoryPosition(key: string): Point3 | null {
  const c = CLOUD_CATEGORIES.find((cat) => categoryKey(cat.name) === key);
  return c ? { x: c.x, y: c.y, z: c.z } : null;
}

/**
 * n Cluster in Lesereihenfolge (links nach rechts, oben nach unten) auf einem lockeren Raster.
 * Liefert ausserdem die Zellgroesse, damit die Cluster nicht ineinander wachsen.
 */
export function gridPositions(n: number, narrow = false): { points: Point3[]; cellW: number; cellH: number } {
  // viele Cluster (z. B. 22 Unterkategorien) auf mehr Reihen verteilen, damit die Labels Platz haben
  // (hoechstens 5 pro Reihe, sonst ueberlagern sich lange Namen wie "Identitätsmissbrauch");
  // narrow: neben der Seitenspalte ist weniger Platz, dann hoechstens 3 pro Reihe
  const rows = narrow ? Math.ceil(n / 3) : n <= 4 ? 1 : n <= 10 ? 2 : Math.ceil(n / 5);
  const cols = Math.ceil(n / rows);
  const cellW = Math.min(300, 1040 / cols);
  const cellH = rows === 1 ? 300 : rows === 2 ? 210 : Math.min(165, 600 / rows);
  // versetzte Tiefe nur bei wenigen Reihen; bei vielen wuerde sie Labels uebereinanderschieben
  const stagger = rows <= 2 ? 1 : 0;
  const points: Point3[] = [];
  for (let i = 0; i < n; i++) {
    const row = Math.floor(i / cols);
    // letzte Reihe mittig, wenn sie nicht voll ist
    const inRow = row === rows - 1 ? n - row * cols : cols;
    const col = i - row * cols;
    points.push({
      x: (col - (inRow - 1) / 2) * cellW,
      y: (row - (rows - 1) / 2) * cellH + (col % 2 ? 14 : -14) * stagger,
      z: (col % 2 ? 40 : -40) * stagger,
    });
  }
  return { points, cellW, cellH };
}

/** Mittelpunkt und Streuung eines Farbbereichs innerhalb eines Clusters (Einheiten des Clusterradius) */
export interface ColorBlob extends Point3 {
  spread: number;
}

/**
 * Teilt ein Cluster nach Gewaltformen in Bereiche auf (wie Tortenstuecke), damit gleiche Farben
 * beieinander liegen. shares: Anzahl Punkte je Gewaltform in fester Reihenfolge.
 */
export function colorBlobs(shares: { category: string; n: number }[]): Map<string, ColorBlob> {
  const total = shares.reduce((s, x) => s + x.n, 0) || 1;
  const result = new Map<string, ColorBlob>();
  let cum = 0;
  shares.forEach(({ category, n }, i) => {
    const angle = ((cum + n / 2) / total) * Math.PI * 2;
    cum += n;
    const share = n / total;
    // grosse Anteile naeher an der Mitte, kleine aussen
    const dist = shares.length === 1 ? 0 : 0.42 - share * 0.22;
    result.set(category, {
      x: Math.cos(angle) * dist,
      y: Math.sin(angle) * dist,
      z: (i % 2 ? 1 : -1) * 0.12,
      spread: 0.12 + Math.sqrt(share) * 0.2,
    });
  });
  return result;
}
