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
import { LEUCHT_ANTEIL, glimmen, leuchten } from '../leuchten';

/**
 * Rotierender 3D-Cluster aus Partikel-Kugeln für den Einstieg.
 * - Auto-Rotation des ganzen Clusters; Klicken und Ziehen dreht ihn per Orbit-Steuerung,
 *   nach dem Loslassen dreht er mit Trägheit aus und kehrt zur Auto-Rotation zurück.
 * - Kommt die Maus in die Nähe, werden Punkte weggeschoben und federn zurück
 *   (Physik nach der Figma-Code-Ebene „Sichtbar · Partikel-Bubbles“).
 */

type Farbe = 'lila' | 'mint' | 'koralle';

interface Kugel {
  farbe: Farbe;
  /** Durchmesser, Abstand zum rechten Rand und nach oben (px, aus Figma) */
  size: number;
  right: number;
  top: number;
  /** Tiefe im Cluster (px, positiv = nach vorne) */
  z: number;
}

interface Punkt {
  kugel: number;
  // Position auf der Einheitskugel
  ux: number;
  uy: number;
  uz: number;
  // Auslenkung durch die Maus (Bildschirmkoordinaten)
  ox: number;
  oy: number;
  vx: number;
  vy: number;
  // zuletzt gezeichnete Position
  sx: number;
  sy: number;
  seed: number;
  /** nur wenige Punkte leuchten */
  leuchtet: boolean;
}

const FARBEN: Record<'dunkel' | 'hell', Record<Farbe, string>> = {
  dunkel: { lila: '169,149,255', mint: '121,219,193', koralle: '255,130,100' },
  hell: { lila: '139,116,240', mint: '31,150,115', koralle: '229,83,46' },
};

const DESKTOP: Kugel[] = [
  { farbe: 'lila', size: 249, right: -71, top: 450, z: 40 },
  { farbe: 'mint', size: 112, right: 283, top: 128, z: -120 },
  { farbe: 'koralle', size: 210, right: -121, top: 716, z: 90 },
  { farbe: 'mint', size: 224, right: 163, top: 592, z: -40 },
  { farbe: 'lila', size: 103, right: 97, top: 777, z: 140 },
  { farbe: 'mint', size: 144, right: 156, top: 407, z: -90 },
];

const MOBIL: Kugel[] = [
  { farbe: 'lila', size: 173, right: -44, top: 610, z: 30 },
  { farbe: 'mint', size: 86, right: -39, top: 557, z: -70 },
  { farbe: 'koralle', size: 104, right: 76, top: 760, z: 60 },
  { farbe: 'mint', size: 82, right: -38, top: 776, z: -40 },
];

const MAUS_RADIUS = 120;
const PERSPEKTIVE = 700;
/** Auto-Rotation (rad pro Frame bei 60 fps) */
const AUTO_DREHUNG = 0.0012;
/** Grundneigung des Clusters */
const GRUNDNEIGUNG = 0.25;
/** Drehung pro Pixel Mausweg */
const ZIEH_FAKTOR = 0.006;

@Component({
  selector: 'app-partikel-bubbles',
  template: '<canvas #canvas aria-hidden="true"></canvas>',
  styles: `
    :host {
      position: absolute;
      inset: 0;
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
export class PartikelBubbles implements AfterViewInit, OnDestroy {
  /** Hell-Modus: dunklere Punktfarben */
  readonly hell = input(false);

  @ViewChild('canvas', { static: true }) private canvasRef!: ElementRef<HTMLCanvasElement>;

  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);
  private readonly zone = inject(NgZone);

  private kugeln: Kugel[] = [];
  private punkte: Punkt[] = [];
  private breite = 0;
  private hoehe = 0;
  private frame = 0;
  private sichtbar = true;
  private einflug = 0;
  private reduziert = false;
  private maus = { x: -9999, y: -9999, aktiv: false };
  /** Ganzes Bild mit der Maus ziehen */
  private ziehen = { aktiv: false, id: -1, letzteX: 0, letzteY: 0 };
  /** Orbit: Gieren (um die senkrechte Achse) und Neigen, mit Geschwindigkeiten */
  private orbit = { gieren: 0, neigen: GRUNDNEIGUNG, vGieren: AUTO_DREHUNG, vNeigen: 0 };
  /** zuletzt gezeichnete Mittelpunkte und Radien, für die Trefferprüfung */
  private mitten: { cx: number; cy: number; r: number }[] = [];

  private resizeObserver?: ResizeObserver;
  private intersectionObserver?: IntersectionObserver;
  private readonly abmelden: (() => void)[] = [];

  ngAfterViewInit(): void {
    if (typeof window === 'undefined' || typeof ResizeObserver === 'undefined') {
      return;
    }
    const motion = window.matchMedia('(prefers-reduced-motion: reduce)');
    this.reduziert = motion.matches;
    this.einflug = this.reduziert ? 1 : 0;

    this.zone.runOutsideAngular(() => {
      this.resizeObserver = new ResizeObserver(() => this.aufbauen());
      this.resizeObserver.observe(this.host.nativeElement);

      this.intersectionObserver = new IntersectionObserver(([eintrag]) => {
        this.sichtbar = eintrag.isIntersecting;
        if (this.sichtbar) {
          this.starten();
        }
      });
      this.intersectionObserver.observe(this.host.nativeElement);

      // Die Fläche selbst lässt Klicks durch, daher die Maus auf dem Abschnitt verfolgen
      const bereich = this.host.nativeElement.parentElement ?? this.host.nativeElement;
      const bewegen = (e: PointerEvent) => {
        const rect = this.host.nativeElement.getBoundingClientRect();
        this.maus = { x: e.clientX - rect.left, y: e.clientY - rect.top, aktiv: true };

        if (this.ziehen.aktiv && e.pointerId === this.ziehen.id) {
          const dx = e.clientX - this.ziehen.letzteX;
          const dy = e.clientY - this.ziehen.letzteY;
          this.ziehen.letzteX = e.clientX;
          this.ziehen.letzteY = e.clientY;
          // Drehrichtung folgt der Maus: nach rechts ziehen dreht die Vorderseite nach rechts
          this.orbit.gieren += dx * ZIEH_FAKTOR;
          this.orbit.neigen = Math.max(-1.3, Math.min(1.3, this.orbit.neigen - dy * ZIEH_FAKTOR));
          this.orbit.vGieren = dx * ZIEH_FAKTOR;
          this.orbit.vNeigen = -dy * ZIEH_FAKTOR;
        } else {
          bereich.style.cursor = this.trifftKugel(this.maus.x, this.maus.y) ? 'grab' : '';
        }
      };
      const druecken = (e: PointerEvent) => {
        bewegen(e);
        // Touch bleibt fürs Scrollen frei; ziehen nur auf einer Kugel
        if (this.reduziert || e.pointerType === 'touch' || e.button !== 0) return;
        if ((e.target as HTMLElement).closest('a, button, input, textarea')) return;
        if (!this.trifftKugel(this.maus.x, this.maus.y)) return;
        e.preventDefault();
        this.ziehen = { aktiv: true, id: e.pointerId, letzteX: e.clientX, letzteY: e.clientY };
        bereich.setPointerCapture(e.pointerId);
        bereich.style.cursor = 'grabbing';
      };
      const loslassen = (e: PointerEvent) => {
        if (!this.ziehen.aktiv || e.pointerId !== this.ziehen.id) return;
        this.ziehen.aktiv = false;
        bereich.releasePointerCapture?.(e.pointerId);
        bereich.style.cursor = 'grab';
      };
      const verlassen = () => {
        if (!this.ziehen.aktiv) this.maus.aktiv = false;
      };
      const reduziertAendern = () => {
        this.reduziert = motion.matches;
        this.einflug = 1;
        this.starten();
      };
      bereich.addEventListener('pointermove', bewegen);
      bereich.addEventListener('pointerdown', druecken);
      bereich.addEventListener('pointerup', loslassen);
      bereich.addEventListener('pointercancel', loslassen);
      bereich.addEventListener('pointerleave', verlassen);
      motion.addEventListener('change', reduziertAendern);
      this.abmelden.push(
        () => bereich.removeEventListener('pointermove', bewegen),
        () => bereich.removeEventListener('pointerdown', druecken),
        () => bereich.removeEventListener('pointerup', loslassen),
        () => bereich.removeEventListener('pointercancel', loslassen),
        () => bereich.removeEventListener('pointerleave', verlassen),
        () => motion.removeEventListener('change', reduziertAendern),
      );
    });
  }

  ngOnDestroy(): void {
    cancelAnimationFrame(this.frame);
    this.resizeObserver?.disconnect();
    this.intersectionObserver?.disconnect();
    this.abmelden.forEach((f) => f());
  }

  private aufbauen(): void {
    const canvas = this.canvasRef.nativeElement;
    const rect = this.host.nativeElement.getBoundingClientRect();
    this.breite = rect.width;
    this.hoehe = rect.height;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = Math.round(this.breite * dpr);
    canvas.height = Math.round(this.hoehe * dpr);
    canvas.getContext('2d')?.setTransform(dpr, 0, 0, dpr, 0, 0);

    const neu = this.breite <= 900 ? MOBIL : DESKTOP;
    if (neu !== this.kugeln) {
      this.kugeln = neu;
      this.punkte = this.punkteErzeugen();
    }
    this.starten();
  }

  /**
   * Punktwolken statt perfekter Kugeln: jede Wolke besteht aus mehreren
   * unregelmäßigen Ballungen mit weichem, ausfransendem Rand.
   * Koordinaten sind relativ zum Radius (1 = Kugelrand).
   */
  private punkteErzeugen(): Punkt[] {
    const punkte: Punkt[] = [];
    const gauss = () => {
      // Box-Muller: normalverteilte Zufallszahl
      const u = 1 - Math.random();
      return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * Math.random());
    };
    this.kugeln.forEach((kugel, index) => {
      const r = kugel.size / 2;
      const anzahl = Math.round(r * r * 0.16);
      // 3 bis 5 Ballungen je Wolke, zufällig um die Mitte verteilt
      const ballungen = Array.from({ length: 3 + Math.floor(Math.random() * 3) }, () => ({
        x: gauss() * 0.28,
        y: gauss() * 0.28,
        z: gauss() * 0.28,
        streuung: 0.25 + Math.random() * 0.2,
      }));
      for (let i = 0; i < anzahl; i++) {
        const b = ballungen[Math.floor(Math.random() * ballungen.length)];
        // einzelne Ausreißer lassen den Rand ausfransen
        const streuung = Math.random() < 0.06 ? b.streuung * 2.2 : b.streuung;
        punkte.push({
          kugel: index,
          ux: b.x + gauss() * streuung,
          uy: b.y + gauss() * streuung,
          uz: b.z + gauss() * streuung,
          // beim Einflug starten die Punkte verstreut
          ox: this.reduziert ? 0 : (Math.random() - 0.5) * this.breite,
          oy: this.reduziert ? 0 : (Math.random() - 0.5) * this.hoehe,
          vx: 0,
          vy: 0,
          sx: 0,
          sy: 0,
          seed: Math.random() * Math.PI * 2,
          leuchtet: Math.random() < LEUCHT_ANTEIL,
        });
      }
    });
    return punkte;
  }

  private trifftKugel(x: number, y: number): boolean {
    return this.mitten.some(({ cx, cy, r }) => (x - cx) ** 2 + (y - cy) ** 2 < (r * 1.1) ** 2);
  }

  private starten(): void {
    cancelAnimationFrame(this.frame);
    let zuletzt = performance.now();
    const schritt = (jetzt: number) => {
      const dt = Math.min((jetzt - zuletzt) / 16.667, 2);
      zuletzt = jetzt;
      this.zeichnen(jetzt, dt);
      if (this.sichtbar && !this.reduziert) {
        this.frame = requestAnimationFrame(schritt);
      }
    };
    this.frame = requestAnimationFrame(schritt);
  }

  private zeichnen(jetzt: number, dt: number): void {
    const ctx = this.canvasRef.nativeElement.getContext('2d');
    if (!ctx) {
      return;
    }
    ctx.clearRect(0, 0, this.breite, this.hoehe);

    const t = this.reduziert ? 0 : jetzt / 1000;
    this.einflug = Math.min(1, this.einflug + dt / 120);
    const feder = (1 - Math.pow(1 - this.einflug, 3)) * 0.022;

    // Orbit: nach dem Loslassen mit Trägheit ausdrehen, dann zurück zur Auto-Rotation
    const o = this.orbit;
    if (!this.ziehen.aktiv && !this.reduziert) {
      o.vGieren += (AUTO_DREHUNG - o.vGieren) * (1 - Math.pow(0.965, dt));
      o.vNeigen *= Math.pow(0.94, dt);
      o.gieren += o.vGieren * dt;
      o.neigen = Math.max(-1.3, Math.min(1.3, o.neigen + o.vNeigen * dt));
      o.neigen += (GRUNDNEIGUNG - o.neigen) * 0.012 * dt;
    }
    const sinG = Math.sin(o.gieren);
    const cosG = Math.cos(o.gieren);
    const sinN = Math.sin(o.neigen);
    const cosN = Math.cos(o.neigen);

    // Drehpunkt: Mitte aller Kugeln
    const lage = this.kugeln.map((k) => ({ x: this.breite - k.right - k.size / 2, y: k.top + k.size / 2, z: k.z }));
    const mx = lage.reduce((a, l) => a + l.x, 0) / lage.length;
    const my = lage.reduce((a, l) => a + l.y, 0) / lage.length;

    const zustand = this.kugeln.map((k, i) => {
      const r = k.size / 2;
      const richtung = i % 2 === 0 ? 1 : -1;
      // Lage relativ zum Drehpunkt, mit leichtem Schweben
      const ox = lage[i].x - mx + Math.sin(t * 0.35 + i * 1.7) * 10;
      const oy = lage[i].y - my + Math.cos(t * 0.29 + i * 2.3) * 12;
      const oz = lage[i].z;
      // Cluster-Drehung: gieren um y, dann neigen um x
      const x1 = ox * cosG + oz * sinG;
      const z1 = -ox * sinG + oz * cosG;
      const y2 = oy * cosN - z1 * sinN;
      const z2 = oy * sinN + z1 * cosN;
      const eigen = t * 0.08 * richtung + i;
      return {
        r,
        x: x1,
        y: y2,
        z: z2,
        sinE: Math.sin(eigen),
        cosE: Math.cos(eigen),
        farbe: FARBEN[this.hell() ? 'hell' : 'dunkel'][k.farbe],
      };
    });

    this.mitten = zustand.map((k) => {
      const perspektive = PERSPEKTIVE / (PERSPEKTIVE - k.z);
      return { cx: mx + k.x * perspektive, cy: my + k.y * perspektive, r: k.r * perspektive };
    });

    for (const p of this.punkte) {
      const k = zustand[p.kugel];

      // Eigendrehung der Kugel, dann dieselbe Cluster-Drehung
      const ex = p.ux * k.cosE + p.uz * k.sinE;
      const ez = -p.ux * k.sinE + p.uz * k.cosE;
      const x1 = ex * cosG + ez * sinG;
      const z1 = -ex * sinG + ez * cosG;
      const y2 = p.uy * cosN - z1 * sinN;
      const z2 = p.uy * sinN + z1 * cosN;

      const perspektive = PERSPEKTIVE / (PERSPEKTIVE - (k.z + z2 * k.r));
      const bx = mx + (k.x + x1 * k.r) * perspektive;
      const by = my + (k.y + y2 * k.r) * perspektive;

      if (!this.reduziert) {
        // Maus schiebt Punkte weg, Feder holt sie zurück
        if (this.maus.aktiv && !this.ziehen.aktiv) {
          const dx = p.sx - this.maus.x;
          const dy = p.sy - this.maus.y;
          const abstand = Math.sqrt(dx * dx + dy * dy) || 1;
          if (abstand < MAUS_RADIUS) {
            const kraft = Math.pow((MAUS_RADIUS - abstand) / MAUS_RADIUS, 1.6) * 3.8;
            p.vx += (dx / abstand) * kraft * dt;
            p.vy += (dy / abstand) * kraft * dt;
          }
        }
        p.vx += -p.ox * feder * dt;
        p.vy += -p.oy * feder * dt;
        p.vx *= Math.pow(0.88, dt);
        p.vy *= Math.pow(0.88, dt);
        p.ox += p.vx * dt;
        p.oy += p.vy * dt;
      }

      // langsames Treiben jedes Punkts, damit die Wolken leben
      const treiben = this.reduziert ? 0 : 1.6;
      p.sx = bx + p.ox + Math.sin(t * 0.7 + p.seed) * treiben;
      p.sy = by + p.oy + Math.cos(t * 0.55 + p.seed * 1.7) * treiben;

      // vorne heller und größer, hinten blasser
      const vorne = Math.max(0, Math.min(1, (z2 + 1) / 2));
      const groesse = (1 + vorne * 1.3) * perspektive;
      ctx.fillStyle = `rgba(${k.farbe},${0.18 + vorne * 0.82})`;
      ctx.fillRect(p.sx, p.sy, groesse, groesse);
      if (p.leuchtet) {
        const h = groesse / 2;
        leuchten(ctx, p.sx + h, p.sy + h, 5 + groesse * 4, k.farbe, glimmen(t, p.seed) * (0.4 + vorne * 0.6), !this.hell());
      }
    }
  }
}
