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
 * Sternenstaub: der Punkt verliert beim Fliegen feine Funken, die hinter ihm zurueckbleiben,
 * langsam auseinandertreiben und verglimmen (eine Spur, keine Huelle rund um den Punkt).
 */
/** neue Funken pro Sekunde */
const SPARK_RATE = 9;
/** Lebensdauer eines Funkens (s): kleinster und groesster Wert */
const SPARK_LIFE_MIN = 1.2;
const SPARK_LIFE_MAX = 2.6;
/** Anfangstempo eines Funkens (px pro Bild bei 60 fps) und Abbremsen pro Bild */
const SPARK_SPEED = 0.25;
const SPARK_DRAG = 0.97;

/** Ein Funke: Position, Bewegung, Alter */
interface Spark {
  x: number;
  y: number;
  vx: number;
  vy: number;
  age: number;
  life: number;
  size: number;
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
 * groesser, hinten blasser), hat immer einen kleinen Schein, leuchtet ab und zu auf und
 * zieht eine feine Spur aus verglimmenden Funken hinter sich her.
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
  private sparks: Spark[] = [];
  /** noch nicht ausgegebener Bruchteil eines Funkens (fuer gleichmaessige Rate) */
  private sparkDebt = 0;
  /** Zeit des letzten Bildes (s) */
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

    // Rand frei lassen, damit auch die Spur nicht abgeschnitten wird
    const rangeX = Math.max(0, Math.min(RANGE_X, this.width / 2 - 40));
    const rangeY = Math.max(0, Math.min(RANGE_Y, this.height / 2 - 60));
    const x = this.width / 2 + px * rangeX + Math.sin(t * 0.7 + SEED) * drift;
    const y = this.height / 2 + py * rangeY + Math.cos(t * 0.55 + SEED * 1.7) * drift;

    // vorne groesser und kraeftiger, hinten kleiner und blasser (Verhaeltnisse wie in der Wolke)
    const front = (pz + 1) / 2;
    const radius = RADIUS * (0.7 + front * 0.6);
    const alpha = 0.35 + front * 0.65;

    // Spur aus Funken: hinter dem Punkt zeichnen (bei "reduzierte Bewegung" keine)
    if (!this.reducedMotion) {
      this.moveSparks(x, y, radius, dt);
      this.drawSparks(ctx, color, alpha);
    }

    // staendiger kleiner Schein (hinten nur leicht schwaecher); beim Aufleuchten groesser und heller
    const flare = shimmer(time, SEED);
    const glowRadius = radius * 4.5 + flare * radius * 4;
    this.glow(ctx, x, y, glowRadius, color, (BASE_GLOW + flare * FLARE_GLOW) * (0.6 + front * 0.4));

    ctx.beginPath();
    ctx.arc(x, y, radius, 0, Math.PI * 2);
    ctx.fillStyle = `rgba(${color},${alpha})`;
    ctx.fill();
  }

  /** neue Funken am Punkt ausgeben, alle bewegen und abgelaufene entfernen */
  private moveSparks(x: number, y: number, radius: number, dt: number): void {
    this.sparkDebt += (SPARK_RATE * dt) / 60;
    for (; this.sparkDebt >= 1; this.sparkDebt--) {
      const angle = Math.random() * Math.PI * 2;
      const speed = SPARK_SPEED * (0.3 + Math.random() * 0.7);
      this.sparks.push({
        // knapp neben dem Punkt, nicht genau in der Mitte
        x: x + (Math.random() - 0.5) * radius,
        y: y + (Math.random() - 0.5) * radius,
        vx: Math.cos(angle) * speed,
        vy: Math.sin(angle) * speed,
        age: 0,
        life: SPARK_LIFE_MIN + Math.random() * (SPARK_LIFE_MAX - SPARK_LIFE_MIN),
        size: 0.8 + Math.random() * 1.2,
      });
    }
    for (const sp of this.sparks) {
      sp.x += sp.vx * dt;
      sp.y += sp.vy * dt;
      sp.vx *= Math.pow(SPARK_DRAG, dt);
      sp.vy *= Math.pow(SPARK_DRAG, dt);
      sp.age += dt / 60;
    }
    this.sparks = this.sparks.filter((sp) => sp.age < sp.life);
  }

  /** Funken als feine runde Punkte, die mit dem Alter blasser und kleiner werden */
  private drawSparks(ctx: CanvasRenderingContext2D, color: string, alpha: number): void {
    for (const sp of this.sparks) {
      const left = 1 - sp.age / sp.life;
      // kurz einblenden, dann langsam verglimmen
      const fade = Math.min(1, sp.age / 0.15) * left * left;
      ctx.beginPath();
      ctx.arc(sp.x, sp.y, sp.size * (0.5 + left * 0.5), 0, Math.PI * 2);
      ctx.fillStyle = `rgba(${color},${0.7 * fade * alpha})`;
      ctx.fill();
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
