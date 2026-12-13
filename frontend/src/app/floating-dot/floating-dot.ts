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
/** Schweben wie in der Wolke, passend zur etwas groesseren Groesse */
const DRIFT = 2;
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
 * Verhaelt sich wie ein Punkt in der Geschichten-Wolke (Schweben, Schimmern), reagiert
 * aber nicht auf die Maus und wechselt langsam durch die Farben der 7 Kategorien.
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

    const time = this.reducedMotion ? 0 : t;
    const drift = this.reducedMotion ? 0 : DRIFT;
    // Schweben wie in der Wolke: kleine Sinus-Bewegung um die Mitte
    const x = this.width / 2 + Math.sin(time * 0.7 + SEED) * drift;
    const y = this.height / 2 + Math.cos(time * 0.55 + SEED * 1.7) * drift;
    const color = this.color(time);

    ctx.beginPath();
    ctx.arc(x, y, RADIUS, 0, Math.PI * 2);
    ctx.fillStyle = `rgb(${color})`;
    ctx.fill();

    // Schimmern wie bei den leuchtenden Wolken-Punkten: meist aus, ab und zu ein Aufleuchten
    this.glow(ctx, x, y, 8 + RADIUS * 4, color, shimmer(time, SEED));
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
