import {
  AfterViewInit,
  ChangeDetectionStrategy,
  Component,
  ElementRef,
  NgZone,
  OnDestroy,
  QueryList,
  ViewChild,
  ViewChildren,
  computed,
  inject,
  input,
  signal,
} from '@angular/core';
import { Geschichte, WOLKEN_KATEGORIEN, geschichtenErzeugen, kategorieFarbe, kategorieRgb } from '../geschichten-daten';
import { LEUCHT_ANTEIL, glimmen, leuchten } from '../leuchten';

/**
 * Geschichten als 3D-Punktwolken: jeder Punkt ist eine Geschichte.
 * - Klick auf einen Punkt öffnet die Geschichte als Popup.
 * - Klick auf einen Kategorienamen zeigt nur diese Wolke; „Alle Kategorien“ führt zurück.
 * - Ziehen dreht den Cluster (Orbit), danach Trägheit und Rückkehr zur Auto-Rotation.
 */

interface Punkt {
  geschichte: Geschichte;
  wolke: number;
  ux: number;
  uy: number;
  uz: number;
  // Einflug-Versatz (Bildschirm)
  ox: number;
  oy: number;
  vx: number;
  vy: number;
  // zuletzt gezeichnet
  sx: number;
  sy: number;
  groesse: number;
  sichtbar: number;
  seed: number;
  /** nur wenige Geschichten leuchten (doppelter Anteil, da es weniger Punkte sind) */
  leuchtet: boolean;
}

/** Feiner, nicht klickbarer Staub, damit die Wolken dichter wirken */
interface Staub {
  wolke: number;
  ux: number;
  uy: number;
  uz: number;
  ox: number;
  oy: number;
  vx: number;
  vy: number;
  seed: number;
}

/** Staubkörner je Geschichte und Grundmenge je Wolke */
const STAUB_JE_GESCHICHTE = 9;
const STAUB_GRUND = 90;

const PERSPEKTIVE = 900;
const AUTO_DREHUNG = 0.0005;
const GRUNDNEIGUNG = 0.2;
const ZIEH_FAKTOR = 0.006;
const KLICK_TOLERANZ = 5;

@Component({
  selector: 'app-geschichten-wolke',
  templateUrl: './geschichten-wolke.html',
  styleUrl: './geschichten-wolke.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { '(document:keydown.escape)': 'onEscape()' },
})
export class GeschichtenWolke implements AfterViewInit, OnDestroy {
  readonly hell = input(false);

  @ViewChild('buehne', { static: true }) private buehneRef!: ElementRef<HTMLElement>;
  @ViewChild('canvas', { static: true }) private canvasRef!: ElementRef<HTMLCanvasElement>;
  @ViewChildren('label') private labelRefs!: QueryList<ElementRef<HTMLButtonElement>>;
  @ViewChild('popupSchliessen') private popupSchliessenRef?: ElementRef<HTMLButtonElement>;

  private readonly zone = inject(NgZone);

  protected readonly kategorien = WOLKEN_KATEGORIEN;
  protected readonly geschichten = geschichtenErzeugen();

  protected readonly filter = signal<string | null>(null);
  protected readonly auswahl = signal<Geschichte | null>(null);
  protected readonly aufgedeckt = signal(false);
  protected readonly listenAnsicht = signal(false);
  protected readonly listenLimit = signal(20);

  protected readonly gefiltert = computed(() => {
    const f = this.filter();
    return f ? this.geschichten.filter((g) => g.kategorie === f) : this.geschichten;
  });

  private punkte: Punkt[] = [];
  private staub: Staub[] = [];
  /** Animierter Zustand je Wolke: sichtbar (0..1) und im Fokus (0..1) */
  private wolken = WOLKEN_KATEGORIEN.map(() => ({ sichtbar: 1, fokus: 0, cx: 0, cy: 0, r: 0 }));
  private orbit = { gieren: 0, neigen: GRUNDNEIGUNG, vGieren: AUTO_DREHUNG, vNeigen: 0 };
  private ziehen = { aktiv: false, id: -1, startX: 0, startY: 0, letzteX: 0, letzteY: 0, bewegt: false };
  private hover = -1;
  private breite = 0;
  private hoehe = 0;
  private frame = 0;
  private sichtbar = false;
  private einflug = 0;
  private reduziert = false;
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
    this.punkte = this.punkteErzeugen();

    this.zone.runOutsideAngular(() => {
      const buehne = this.buehneRef.nativeElement;
      this.resizeObserver = new ResizeObserver(() => this.groesseAnpassen());
      this.resizeObserver.observe(buehne);

      this.intersectionObserver = new IntersectionObserver(([eintrag]) => {
        this.sichtbar = eintrag.isIntersecting;
        if (this.sichtbar) {
          this.starten();
        } else {
          cancelAnimationFrame(this.frame);
        }
      });
      this.intersectionObserver.observe(buehne);

      const canvas = this.canvasRef.nativeElement;
      const position = (e: PointerEvent) => {
        const rect = canvas.getBoundingClientRect();
        return { x: e.clientX - rect.left, y: e.clientY - rect.top };
      };
      const druecken = (e: PointerEvent) => {
        if (e.button !== 0) return;
        this.ziehen = {
          aktiv: true, id: e.pointerId, startX: e.clientX, startY: e.clientY,
          letzteX: e.clientX, letzteY: e.clientY, bewegt: false,
        };
        // Touch: nur Antippen, Wischen bleibt fürs Scrollen frei
        if (e.pointerType !== 'touch') {
          canvas.setPointerCapture(e.pointerId);
        }
      };
      const bewegen = (e: PointerEvent) => {
        const { x, y } = position(e);
        if (this.ziehen.aktiv && e.pointerId === this.ziehen.id) {
          if (Math.hypot(e.clientX - this.ziehen.startX, e.clientY - this.ziehen.startY) > KLICK_TOLERANZ) {
            this.ziehen.bewegt = true;
          }
          if (this.ziehen.bewegt && e.pointerType !== 'touch' && !this.reduziert) {
            const dx = e.clientX - this.ziehen.letzteX;
            const dy = e.clientY - this.ziehen.letzteY;
            this.orbit.gieren += dx * ZIEH_FAKTOR;
            this.orbit.neigen = Math.max(-1.3, Math.min(1.3, this.orbit.neigen - dy * ZIEH_FAKTOR));
            this.orbit.vGieren = dx * ZIEH_FAKTOR;
            this.orbit.vNeigen = -dy * ZIEH_FAKTOR;
            canvas.style.cursor = 'grabbing';
          }
          this.ziehen.letzteX = e.clientX;
          this.ziehen.letzteY = e.clientY;
          return;
        }
        this.hover = this.trefferSuchen(x, y);
        canvas.style.cursor = this.hover >= 0 ? 'pointer' : 'grab';
        if (this.reduziert) this.zeichnen(performance.now(), 0);
      };
      const loslassen = (e: PointerEvent) => {
        if (!this.ziehen.aktiv || e.pointerId !== this.ziehen.id) return;
        const warKlick = !this.ziehen.bewegt;
        this.ziehen.aktiv = false;
        canvas.style.cursor = 'grab';
        if (warKlick) {
          const { x, y } = position(e);
          const treffer = this.trefferSuchen(x, y);
          if (treffer >= 0) {
            this.zone.run(() => this.oeffnen(this.punkte[treffer].geschichte));
          }
        }
      };
      const verlassen = () => {
        if (!this.ziehen.aktiv) this.hover = -1;
      };
      const reduziertAendern = () => {
        this.reduziert = motion.matches;
        this.einflug = 1;
        this.starten();
      };
      canvas.addEventListener('pointerdown', druecken);
      canvas.addEventListener('pointermove', bewegen);
      canvas.addEventListener('pointerup', loslassen);
      canvas.addEventListener('pointercancel', loslassen);
      canvas.addEventListener('pointerleave', verlassen);
      motion.addEventListener('change', reduziertAendern);
      this.abmelden.push(
        () => canvas.removeEventListener('pointerdown', druecken),
        () => canvas.removeEventListener('pointermove', bewegen),
        () => canvas.removeEventListener('pointerup', loslassen),
        () => canvas.removeEventListener('pointercancel', loslassen),
        () => canvas.removeEventListener('pointerleave', verlassen),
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

  // ---------- Bedienung ----------

  protected kategorieWaehlen(name: string): void {
    this.filter.set(this.filter() === name ? null : name);
    this.listenLimit.set(20);
    const g = this.auswahl();
    if (g && this.filter() && g.kategorie !== this.filter()) {
      this.auswahl.set(null);
    }
    this.starten();
  }

  protected alleZeigen(): void {
    this.filter.set(null);
    this.listenLimit.set(20);
    this.starten();
  }

  protected oeffnen(g: Geschichte): void {
    this.auswahl.set(g);
    this.aufgedeckt.set(false);
    this.starten();
    // Fokus ins Popup, damit Tastatur und Screenreader folgen
    setTimeout(() => this.popupSchliessenRef?.nativeElement.focus());
  }

  protected schliessen(): void {
    this.auswahl.set(null);
    this.starten();
  }

  protected onEscape(): void {
    if (this.auswahl()) {
      this.schliessen();
    } else if (this.filter()) {
      this.alleZeigen();
    }
  }

  /** CSS-Farbe einer Kategorie */
  protected farbe(kategorie: string): string {
    return kategorieFarbe(kategorie, this.hell());
  }

  // ---------- Wolken ----------

  private punkteErzeugen(): Punkt[] {
    const gauss = () => {
      const u = 1 - Math.random();
      return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * Math.random());
    };
    const ballungen = WOLKEN_KATEGORIEN.map(() =>
      Array.from({ length: 2 + Math.floor(Math.random() * 3) }, () => ({
        x: gauss() * 0.25,
        y: gauss() * 0.25,
        z: gauss() * 0.25,
        streuung: 0.28 + Math.random() * 0.15,
      })),
    );
    const einflugX = () => (this.reduziert ? 0 : (Math.random() - 0.5) * 1400);
    const einflugY = () => (this.reduziert ? 0 : (Math.random() - 0.5) * 700);

    this.staub = [];
    WOLKEN_KATEGORIEN.forEach((k, wolke) => {
      const anzahl = STAUB_GRUND + k.anzahl * STAUB_JE_GESCHICHTE;
      for (let i = 0; i < anzahl; i++) {
        const b = ballungen[wolke][Math.floor(Math.random() * ballungen[wolke].length)];
        // Staub streut etwas weiter als die Geschichten, der Rand franst aus
        const streuung = b.streuung * (Math.random() < 0.15 ? 2.2 : 1.15);
        this.staub.push({
          wolke,
          ux: b.x + gauss() * streuung,
          uy: b.y + gauss() * streuung,
          uz: b.z + gauss() * streuung,
          ox: einflugX(),
          oy: einflugY(),
          vx: 0,
          vy: 0,
          seed: Math.random() * Math.PI * 2,
        });
      }
    });

    return this.geschichten.map((g) => {
      const wolke = WOLKEN_KATEGORIEN.findIndex((k) => k.name === g.kategorie);
      const b = ballungen[wolke][Math.floor(Math.random() * ballungen[wolke].length)];
      const streuung = Math.random() < 0.08 ? b.streuung * 2 : b.streuung;
      return {
        geschichte: g,
        wolke,
        ux: b.x + gauss() * streuung,
        uy: b.y + gauss() * streuung,
        uz: b.z + gauss() * streuung,
        ox: this.reduziert ? 0 : (Math.random() - 0.5) * 1400,
        oy: this.reduziert ? 0 : (Math.random() - 0.5) * 700,
        vx: 0,
        vy: 0,
        sx: -999,
        sy: -999,
        groesse: 0,
        sichtbar: 1,
        seed: Math.random() * Math.PI * 2,
        leuchtet: Math.random() < LEUCHT_ANTEIL * 2,
      };
    });
  }

  private groesseAnpassen(): void {
    const canvas = this.canvasRef.nativeElement;
    const rect = this.buehneRef.nativeElement.getBoundingClientRect();
    this.breite = rect.width;
    this.hoehe = rect.height;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = Math.round(this.breite * dpr);
    canvas.height = Math.round(this.hoehe * dpr);
    canvas.getContext('2d')?.setTransform(dpr, 0, 0, dpr, 0, 0);
    this.starten();
  }

  private trefferSuchen(x: number, y: number): number {
    let bester = -1;
    let besterAbstand = Infinity;
    this.punkte.forEach((p, i) => {
      if (p.sichtbar < 0.5) return;
      const abstand = Math.hypot(p.sx - x, p.sy - y);
      if (abstand < p.groesse + 8 && abstand < besterAbstand) {
        bester = i;
        besterAbstand = abstand;
      }
    });
    return bester;
  }

  private starten(): void {
    if (!this.sichtbar || typeof requestAnimationFrame === 'undefined') return;
    cancelAnimationFrame(this.frame);
    let zuletzt = performance.now();
    const schritt = (jetzt: number) => {
      const dt = Math.min((jetzt - zuletzt) / 16.667, 2);
      zuletzt = jetzt;
      const inBewegung = this.zeichnen(jetzt, dt);
      if (this.sichtbar && (!this.reduziert || inBewegung)) {
        this.frame = requestAnimationFrame(schritt);
      }
    };
    this.frame = requestAnimationFrame(schritt);
  }

  /** Zeichnet ein Bild; gibt zurück, ob noch Übergänge laufen (für reduzierte Bewegung) */
  private zeichnen(jetzt: number, dt: number): boolean {
    const ctx = this.canvasRef.nativeElement.getContext('2d');
    if (!ctx || !this.breite) return false;
    ctx.clearRect(0, 0, this.breite, this.hoehe);

    const t = this.reduziert ? 0 : jetzt / 1000;
    this.einflug = Math.min(1, this.einflug + dt / 120);
    const feder = (1 - Math.pow(1 - this.einflug, 3)) * 0.022;

    // Orbit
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

    // Maßstab: Desktop-Layout ist für 1240 px Breite gedacht
    const skalaX = Math.min(1, this.breite / 1240);
    const skala = Math.max(0.55, skalaX);
    const mx = this.breite / 2;
    const my = this.hoehe / 2;

    // Filter-Übergang
    const filter = this.filter();
    let inBewegung = false;
    const tempo = this.reduziert ? 1 : 1 - Math.pow(0.9, dt);
    const lagen = WOLKEN_KATEGORIEN.map((k, i) => {
      const w = this.wolken[i];
      const zielSichtbar = !filter || filter === k.name ? 1 : 0;
      const zielFokus = filter === k.name ? 1 : 0;
      w.sichtbar += (zielSichtbar - w.sichtbar) * tempo;
      w.fokus += (zielFokus - w.fokus) * tempo;
      if (Math.abs(zielSichtbar - w.sichtbar) > 0.01 || Math.abs(zielFokus - w.fokus) > 0.01) inBewegung = true;

      const basisR = (34 + Math.sqrt(k.anzahl) * 11) * skala;
      const r = basisR * (1 + w.fokus * (Math.min(this.hoehe * 0.36, 230) / basisR - 1));
      // im Fokus zur Mitte wandern
      const ox = k.x * skalaX * 0.95 * (1 - w.fokus);
      const oy = k.y * skala * (1 - w.fokus);
      const oz = k.z * skala * (1 - w.fokus);
      const x1 = ox * cosG + oz * sinG;
      const z1 = -ox * sinG + oz * cosG;
      const y2 = oy * cosN - z1 * sinN;
      const z2 = oy * sinN + z1 * cosN;
      const perspektive = PERSPEKTIVE / (PERSPEKTIVE - z2);
      w.cx = mx + x1 * perspektive;
      w.cy = my + y2 * perspektive;
      w.r = r * perspektive;
      return { x: x1, y: y2, z: z2, r };
    });

    const hell = this.hell();
    const farben = WOLKEN_KATEGORIEN.map((k) => kategorieRgb(k.name, hell));
    const auswahl = this.auswahl();
    const treiben = this.reduziert ? 0 : 1.4;

    // Staub zuerst, damit die Geschichten-Punkte darüber liegen
    for (const s of this.staub) {
      const w = this.wolken[s.wolke];
      if (w.sichtbar < 0.02) continue;
      const l = lagen[s.wolke];
      const x1 = s.ux * cosG + s.uz * sinG;
      const z1 = -s.ux * sinG + s.uz * cosG;
      const y2 = s.uy * cosN - z1 * sinN;
      const z2 = s.uy * sinN + z1 * cosN;
      const perspektive = PERSPEKTIVE / (PERSPEKTIVE - (l.z + z2 * l.r));
      if (!this.reduziert) {
        s.vx = (s.vx - s.ox * feder * dt) * Math.pow(0.88, dt);
        s.vy = (s.vy - s.oy * feder * dt) * Math.pow(0.88, dt);
        s.ox += s.vx * dt;
        s.oy += s.vy * dt;
      }
      const sx = mx + (l.x + x1 * l.r) * perspektive + s.ox + Math.sin(t * 0.6 + s.seed) * treiben;
      const sy = my + (l.y + y2 * l.r) * perspektive + s.oy + Math.cos(t * 0.45 + s.seed * 1.7) * treiben;
      const vorne = Math.max(0, Math.min(1, (z2 + 1) / 2));
      const groesse = (0.9 + vorne * 0.9) * perspektive;
      ctx.fillStyle = `rgba(${farben[s.wolke]},${(0.18 + vorne * 0.42) * w.sichtbar})`;
      ctx.fillRect(sx, sy, groesse, groesse);
    }

    this.punkte.forEach((p, i) => {
      const w = this.wolken[p.wolke];
      const l = lagen[p.wolke];
      p.sichtbar = w.sichtbar;
      if (w.sichtbar < 0.02) {
        p.sx = p.sy = -999;
        return;
      }
      const x1 = p.ux * cosG + p.uz * sinG;
      const z1 = -p.ux * sinG + p.uz * cosG;
      const y2 = p.uy * cosN - z1 * sinN;
      const z2 = p.uy * sinN + z1 * cosN;
      const perspektive = PERSPEKTIVE / (PERSPEKTIVE - (l.z + z2 * l.r));

      if (!this.reduziert) {
        p.vx += -p.ox * feder * dt;
        p.vy += -p.oy * feder * dt;
        p.vx *= Math.pow(0.88, dt);
        p.vy *= Math.pow(0.88, dt);
        p.ox += p.vx * dt;
        p.oy += p.vy * dt;
      }
      p.sx = mx + (l.x + x1 * l.r) * perspektive + p.ox + Math.sin(t * 0.7 + p.seed) * treiben;
      p.sy = my + (l.y + y2 * l.r) * perspektive + p.oy + Math.cos(t * 0.55 + p.seed * 1.7) * treiben;

      const vorne = Math.max(0, Math.min(1, (z2 + 1) / 2));
      const hervorgehoben = i === this.hover || p.geschichte === auswahl;
      p.groesse = (1.8 + vorne * 1.8) * perspektive * (hervorgehoben ? 1.7 : 1);
      const farbe = farben[p.wolke];

      ctx.beginPath();
      ctx.arc(p.sx, p.sy, p.groesse, 0, Math.PI * 2);
      ctx.fillStyle = `rgba(${farbe},${(0.35 + vorne * 0.65) * w.sichtbar})`;
      ctx.fill();

      // punktuelles Glimmen; der Punkt unter der Maus bzw. die offene Geschichte leuchtet immer
      const glanz = hervorgehoben ? 1 : p.leuchtet ? glimmen(t, p.seed) * (0.4 + vorne * 0.6) : 0;
      leuchten(ctx, p.sx, p.sy, 8 + p.groesse * 4, farbe, glanz * w.sichtbar, !this.hell());

      if (hervorgehoben) {
        ctx.beginPath();
        ctx.arc(p.sx, p.sy, p.groesse + 5, 0, Math.PI * 2);
        ctx.strokeStyle = `rgba(${farbe},0.9)`;
        ctx.lineWidth = 1.5;
        ctx.stroke();
      }
    });

    // Kategorienamen über den Wolken
    this.labelRefs?.forEach((ref, i) => {
      const w = this.wolken[i];
      const el = ref.nativeElement;
      el.style.transform = `translate(${w.cx}px, ${w.cy - w.r * 0.75}px) translate(-50%, -100%)`;
      el.style.opacity = String(w.sichtbar);
      el.style.visibility = w.sichtbar < 0.05 ? 'hidden' : 'visible';
      el.tabIndex = w.sichtbar < 0.5 ? -1 : 0;
    });

    return inBewegung;
  }
}
