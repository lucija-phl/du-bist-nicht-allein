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

/** Radius des Punktes (px): etwas groesser als ein Punkt in der Geschichten-Wolke (ca. 3-4 px) */
const RADIUS = 7;
/** Sekunden pro Farbe, inklusive Uebergang zur naechsten */
const SECONDS_PER_COLOR = 4;
/** leichtes Zittern zusaetzlich zur Bahn, wie bei den Wolken-Punkten */
const DRIFT = 2;
/** Grundtempo der Bahn (rad/s): eine grosse Runde dauert etwa 2*PI/0.48 = 13 s */
const SPEED = 0.48;
/** wie weit der Punkt wandert (px), hoechstens; auf kleinen Flaechen entsprechend weniger */
const RANGE_X = 340;
const RANGE_Y = 220;
/** Staerke des staendigen Scheins (0..1) und des Aufleuchtens obendrauf */
const BASE_GLOW = 0.55;
const FLARE_GLOW = 0.75;
/** fester Zufallswert fuer Schweben und Schimmern (wie "seed" bei den Wolken-Punkten) */
const SEED = 2.7;

/**
 * Staub wie in der Geschichten-Wolke: ein paar lockere Klumpen (Gauss-Verteilung), feine
 * Quadrate, vorne kraeftiger. Er liegt ueber der ganzen Flaeche, durch die der Punkt fliegt,
 * und bleibt weitgehend an seinem Platz: jedes Korn zittert leicht und treibt sehr langsam,
 * der Punkt zieht ihn nur ein klein wenig mit.
 */
/** Anzahl der Staubkoerner */
const DUST_COUNT = 80;
/** Anzahl der Klumpen, wie "lumps" in der Wolke */
const DUST_LUMPS = 3;
/** wie stark der Staub der Bewegung des Punkts folgt (0 = gar nicht, 1 = ganz) */
const DUST_PULL = 0.12;
/** Staerke der Feder, mit der jedes Korn zu seinem Platz zurueckkehrt */
const DUST_FOLLOW = 0.018;
/** leichtes Zittern wie in der Wolke (px) und sehr langsames Treiben (px) */
const DUST_JITTER = 1.4;
const DUST_FLOAT = 5;

/** Ein Staubkorn: fester Platz auf der Flugflaeche, eigenes langsames Treiben */
interface Dust {
  /** Platz relativ zur Flugflaeche (1 = Rand der Flugbahn) und Tiefe (-1 hinten .. 1 vorne) */
  hx: number;
  hy: number;
  depth: number;
  /** Tempo des langsamen Treibens und Zufallswert fuer Zittern und Phase */
  speed: number;
  seed: number;
  /** eigene Federstaerke, damit nicht alle gleich reagieren */
  follow: number;
  x: number;
  y: number;
  vx: number;
  vy: number;
  placed: boolean;
}

/** Normalverteilter Zufallswert (wie gauss() in der Wolke) */
function gauss(): number {
  return Math.sqrt(-2 * Math.log(1 - Math.random())) * Math.cos(2 * Math.PI * Math.random());
}

/** Staub einmal anlegen: um ein paar Klumpen gestreut, einzelne Koerner weiter aussen */
function createDust(): Dust[] {
  // Klumpen weit auseinander und locker, damit der Staub sich ueber die Flaeche verteilt
  const lumps = Array.from({ length: DUST_LUMPS }, () => ({
    x: gauss() * 0.45,
    y: gauss() * 0.45,
    z: gauss() * 0.25,
    spread: 0.35 + Math.random() * 0.2,
  }));
  return Array.from({ length: DUST_COUNT }, () => {
    const l = lumps[Math.floor(Math.random() * lumps.length)];
    // ein Drittel ganz locker verstreut, der Rest um die Klumpen
    const s = l.spread * (Math.random() < 0.35 ? 2.2 : 1.15);
    return {
      // Platz relativ zur Flugflaeche (1 = so weit, wie der Punkt hoechstens fliegt)
      hx: l.x + gauss() * s,
      hy: l.y + gauss() * s,
      depth: Math.max(-1, Math.min(1, (l.z + gauss() * s) * 2)),
      speed: 0.08 + Math.random() * 0.14,
      seed: Math.random() * Math.PI * 2,
      follow: DUST_FOLLOW * (0.5 + Math.random()),
      x: 0,
      y: 0,
      vx: 0,
      vy: 0,
      placed: false,
    };
  });
}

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
 * Um ihn eine kleine Staubwolke wie in der Geschichten-Wolke.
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
  private readonly dust = createDust();
  /** Zeit des letzten Bildes (s), fuer die Federbewegung des Staubs */
  private lastT = 0;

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
    // Zeitschritt in "Bildern bei 60 fps", begrenzt (z. B. nach einer Pause im Hintergrund)
    const dt = this.lastT ? Math.min((t - this.lastT) * 60, 2) : 1;
    this.lastT = t;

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

    // Rand frei lassen (Staub ganz aussen darf abgeschnitten werden)
    const rangeX = Math.max(0, Math.min(RANGE_X, this.width / 2 - 56));
    const rangeY = Math.max(0, Math.min(RANGE_Y, this.height / 2 - 80));
    const x = this.width / 2 + px * rangeX + Math.sin(t * 0.7 + SEED) * drift;
    const y = this.height / 2 + py * rangeY + Math.cos(t * 0.55 + SEED * 1.7) * drift;

    // vorne groesser und kraeftiger, hinten kleiner und blasser (Verhaeltnisse wie in der Wolke)
    const front = (pz + 1) / 2;
    const radius = RADIUS * (0.7 + front * 0.6);
    const alpha = 0.35 + front * 0.65;

    // Staub bewegen; hinter dem Punkt zuerst zeichnen, davor zum Schluss
    const dust = this.moveDust(x, y, rangeX, rangeY, time, dt);
    this.drawDust(ctx, dust, color, front, false);

    // staendiger kleiner Schein (hinten nur leicht schwaecher); beim Aufleuchten groesser und heller
    const flare = shimmer(time, SEED);
    const glowRadius = radius * 4.5 + flare * radius * 4;
    this.glow(ctx, x, y, glowRadius, color, (BASE_GLOW + flare * FLARE_GLOW) * (0.6 + front * 0.4));

    ctx.beginPath();
    ctx.arc(x, y, radius, 0, Math.PI * 2);
    ctx.fillStyle = `rgba(${color},${alpha})`;
    ctx.fill();

    this.drawDust(ctx, dust, color, front, true);
  }

  /**
   * Staub bewegen: Zielplatz = eigener Platz auf der Flugflaeche + sehr langsames Treiben +
   * ein kleiner Teil der Bewegung des Punkts. Eine weiche Feder zieht jedes Korn dorthin.
   */
  private moveDust(
    x: number,
    y: number,
    rangeX: number,
    rangeY: number,
    time: number,
    dt: number,
  ): { d: Dust; depth: number }[] {
    const cx = this.width / 2;
    const cy = this.height / 2;
    // etwas ueber die Flugbahn hinaus, damit auch der Rand der Bahn Staub hat
    const spreadX = rangeX + 40;
    const spreadY = rangeY + 40;
    return this.dust.map((d) => {
      const fx = Math.sin(time * d.speed + d.seed) * DUST_FLOAT;
      const fy = Math.cos(time * d.speed * 0.8 + d.seed * 1.7) * DUST_FLOAT;
      const tx = cx + d.hx * spreadX + (x - cx) * DUST_PULL + fx;
      const ty = cy + d.hy * spreadY + (y - cy) * DUST_PULL + fy;

      if (!d.placed || this.reducedMotion) {
        // erstes Bild bzw. "reduzierte Bewegung": direkt an den Platz
        d.x = tx;
        d.y = ty;
        d.vx = d.vy = 0;
        d.placed = true;
      } else {
        d.vx = (d.vx + (tx - d.x) * d.follow * dt) * Math.pow(0.88, dt);
        d.vy = (d.vy + (ty - d.y) * d.follow * dt) * Math.pow(0.88, dt);
        d.x += d.vx * dt;
        d.y += d.vy * dt;
      }
      return { d, depth: d.depth };
    });
  }

  /** Staub zeichnen wie in der Wolke: feine Quadrate, vorne groesser und kraeftiger, leichtes Zittern */
  private drawDust(
    ctx: CanvasRenderingContext2D,
    dust: { d: Dust; depth: number }[],
    color: string,
    front: number,
    inFront: boolean,
  ): void {
    const t = this.reducedMotion ? 0 : this.lastT;
    const jitter = this.reducedMotion ? 0 : DUST_JITTER;
    for (const { d, depth } of dust) {
      if (depth >= 0 !== inFront) continue;
      const f = Math.max(0, Math.min(1, front + depth * 0.35));
      const size = 0.9 + f * 0.9;
      const sx = d.x + Math.sin(t * 0.6 + d.seed) * jitter;
      const sy = d.y + Math.cos(t * 0.45 + d.seed * 1.7) * jitter;
      ctx.fillStyle = `rgba(${color},${0.18 + f * 0.42})`;
      ctx.fillRect(sx - size / 2, sy - size / 2, size, size);
    }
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
