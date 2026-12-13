import {
  AfterViewInit,
  ChangeDetectionStrategy,
  Component,
  ElementRef,
  NgZone,
  OnDestroy,
  ViewChild,
  inject,
  input,
} from '@angular/core';
import { CLOUD_CATEGORIES, categoryRgb } from '../story-data';
import { shimmer } from '../glow';

/** Radius des Punktes (px): ein klein wenig groesser als ein Punkt in der Geschichten-Wolke (ca. 3-4 px) */
const RADIUS = 5;
/** Sekunden pro Farbe, inklusive Uebergang zur naechsten */
const SECONDS_PER_COLOR = 4;
/** leichtes Zittern zusaetzlich zur Bahn, wie bei den Wolken-Punkten */
const DRIFT = 2;
/** Grundtempo der Bahn (rad/s): eine grosse Runde dauert etwa 2*PI/0.48 = 13 s */
const SPEED = 0.48;
/** wie weit der Punkt wandert (px), hoechstens; auf kleinen Flaechen entsprechend weniger */
const RANGE_X = 150;
const RANGE_Y = 100;
/** Staerke des staendigen Scheins (0..1) und des Aufleuchtens obendrauf */
const BASE_GLOW = 0.55;
const FLARE_GLOW = 0.75;
/** fester Zufallswert fuer Schweben und Schimmern (wie "seed" bei den Wolken-Punkten) */
const SEED = 2.7;

/** Die Farben der Oberkategorien ohne "Sonstige" als [r, g, b] */
function categoryColors(light: boolean): number[][] {
  return CLOUD_CATEGORIES.filter((c) => c.light).map((c) =>
    categoryRgb(c.name, light).split(',').map(Number),
  );
}

/** weicher Uebergang (am Anfang und Ende langsam) */
function ease(x: number): number {
  return x * x * (3 - 2 * x);
}

/**
 * Ein einzelner schwebender Punkt neben "Deine Geschichte zaehlt".
 * Verhaelt sich wie ein Punkt in der Geschichten-Wolke: wandert durch den Raum (vorne
 * groesser, hinten blasser), hat immer einen kleinen Schein und leuchtet ab und zu auf.
 * Reagiert nicht auf die Maus und wechselt langsam durch die Farben der Kategorien.
 */
@Component({
  selector: 'app-floating-dot',
  template: '<canvas #canvas aria-hidden="true"></canvas>',
  styles: `
    :host {
      display: block;
      pointer-events: none;
    }
    canvas {
      display: block;
      width: 100%;
      height: 100%;
    }
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class FloatingDot implements AfterViewInit, OnDestroy {
  /** Hellmodus: Farben wie in der Wolke im Hellmodus, Leuchten ohne Aufhellen */
  readonly light = input(false);

  @ViewChild('canvas', { static: true }) private canvasRef!: ElementRef<HTMLCanvasElement>;
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);
  private readonly zone = inject(NgZone);

  private width = 0;
  private height = 0;
  private frame = 0;
  private visible = true;
  private reducedMotion = false;
  private resizeObserver?: ResizeObserver;
  private intersectionObserver?: IntersectionObserver;

  ngAfterViewInit(): void {
    if (typeof window === 'undefined' || typeof ResizeObserver === 'undefined') return;
    this.reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    // Animation ausserhalb von Angular, damit nicht jedes Bild eine Aktualisierung ausloest
    this.zone.runOutsideAngular(() => {
      this.resizeObserver = new ResizeObserver(() => this.resize());
      this.resizeObserver.observe(this.host.nativeElement);
      // nur zeichnen, solange der Punkt zu sehen ist
      this.intersectionObserver = new IntersectionObserver(([entry]) => {
        this.visible = entry.isIntersecting;
        if (this.visible) this.start();
      });
      this.intersectionObserver.observe(this.host.nativeElement);
    });
  }

  ngOnDestroy(): void {
    cancelAnimationFrame(this.frame);
    this.resizeObserver?.disconnect();
    this.intersectionObserver?.disconnect();
  }

  private resize(): void {
    const rect = this.host.nativeElement.getBoundingClientRect();
    this.width = rect.width;
    this.height = rect.height;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const canvas = this.canvasRef.nativeElement;
    canvas.width = Math.round(this.width * dpr);
    canvas.height = Math.round(this.height * dpr);
    canvas.getContext('2d')?.setTransform(dpr, 0, 0, dpr, 0, 0);
    this.start();
  }

  private start(): void {
    cancelAnimationFrame(this.frame);
    const step = (now: number) => {
      this.draw(now / 1000);
      // bei "reduzierte Bewegung" nur einmal ruhig zeichnen
      if (this.visible && !this.reducedMotion) this.frame = requestAnimationFrame(step);
    };
    this.frame = requestAnimationFrame(step);
  }

  /** Aktuelle Farbe: langsam von einer Kategorienfarbe zur naechsten ueberblenden */
  private color(t: number): string {
    const colors = categoryColors(this.light());
    const pos = (t / SECONDS_PER_COLOR) % colors.length;
    const from = colors[Math.floor(pos)];
    const to = colors[(Math.floor(pos) + 1) % colors.length];
    const k = ease(pos % 1);
    return from.map((v, i) => Math.round(v + (to[i] - v) * k)).join(',');
  }

  private draw(t: number): void {
    const ctx = this.canvasRef.nativeElement.getContext('2d');
    if (!ctx || !this.width) return;
    ctx.clearRect(0, 0, this.width, this.height);

    // Farbe laeuft immer weiter; Bahn, Zittern und Aufleuchten nur ohne "reduzierte Bewegung"
    const color = this.color(t);
    const time = this.reducedMotion ? 0 : t;
    const drift = this.reducedMotion ? 0 : DRIFT;

    // Bahn im Raum: ueberlagerte Sinuswellen mit unterschiedlichem Tempo, damit es kein
    // exakter Kreis wird. Werte etwa -1..1; z = Tiefe (1 = vorne, -1 = hinten).
    const a = time * SPEED;
    const px = 0.75 * Math.sin(a) + 0.25 * Math.sin(a * 2.3 + 1.1);
    const py = 0.7 * Math.sin(a * 0.8 + 2) + 0.3 * Math.sin(a * 1.9 + 0.4);
    const pz = Math.cos(a * 0.9 + 0.6);

    const rangeX = Math.min(RANGE_X, this.width / 2 - 40);
    const rangeY = Math.min(RANGE_Y, this.height / 2 - 40);
    const x = this.width / 2 + px * rangeX + Math.sin(t * 0.7 + SEED) * drift;
    const y = this.height / 2 + py * rangeY + Math.cos(t * 0.55 + SEED * 1.7) * drift;

    // vorne groesser und kraeftiger, hinten kleiner und blasser (Verhaeltnisse wie in der Wolke)
    const front = (pz + 1) / 2;
    const radius = RADIUS * (0.7 + front * 0.6);
    const alpha = 0.35 + front * 0.65;

    // staendiger kleiner Schein (hinten nur leicht schwaecher); beim Aufleuchten groesser und heller
    const flare = shimmer(time, SEED);
    const glowRadius = radius * 4.5 + flare * radius * 4;
    this.glow(ctx, x, y, glowRadius, color, (BASE_GLOW + flare * FLARE_GLOW) * (0.6 + front * 0.4));

    ctx.beginPath();
    ctx.arc(x, y, radius, 0, Math.PI * 2);
    ctx.fillStyle = `rgba(${color},${alpha})`;
    ctx.fill();
  }

  /**
   * Leuchten wie drawGlow in glow.ts (gleiche Abstufung), aber ohne Zwischenspeicher pro Farbe:
   * die Farbe aendert sich hier in jedem Bild, der Speicher wuerde sonst immer weiter wachsen.
   */
  private glow(
    ctx: CanvasRenderingContext2D,
    x: number,
    y: number,
    radius: number,
    rgb: string,
    strength: number,
  ): void {
    if (strength <= 0.01) return;
    const gradient = ctx.createRadialGradient(x, y, 0, x, y, radius);
    gradient.addColorStop(0, `rgba(${rgb},${0.9 * strength})`);
    gradient.addColorStop(0.25, `rgba(${rgb},${0.35 * strength})`);
    gradient.addColorStop(1, `rgba(${rgb},0)`);
    const previous = ctx.globalCompositeOperation;
    // auf dunklem Hintergrund additiv, auf hellem normal ueberblenden
    ctx.globalCompositeOperation = this.light() ? 'source-over' : 'lighter';
    ctx.fillStyle = gradient;
    ctx.fillRect(x - radius, y - radius, radius * 2, radius * 2);
    ctx.globalCompositeOperation = previous;
  }
}
