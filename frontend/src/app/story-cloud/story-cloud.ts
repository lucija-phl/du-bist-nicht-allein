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
import { Story, CLOUD_CATEGORIES, generateStories, categoryColor, categoryRgb, storiesFromApi } from '../story-data';
import { GLOW_SHARE, shimmer, drawGlow } from '../glow';
import { Api, MAX_PAGE_SIZE, StoryDetail, StorySummary } from '../api';

/** Ladezustand der Geschichten: laden, echte Daten oder Beispiele (Backend nicht erreichbar) */
type Source = 'loading' | 'live' | 'examples';

/**
 * Stories as 3D point clouds: every dot is a story.
 * - Clicking a dot opens the story as a popup.
 * - Clicking a category name shows only that cloud; "Alle Kategorien" goes back.
 * - Dragging rotates the cluster (orbit), followed by inertia and a return to auto-rotation.
 */

interface Dot {
  story: Story;
  cloud: number;
  ux: number;
  uy: number;
  uz: number;
  // fly-in offset (screen)
  ox: number;
  oy: number;
  vx: number;
  vy: number;
  // last drawn
  sx: number;
  sy: number;
  size: number;
  visible: number;
  seed: number;
  /** only a few stories glow (double share, since there are fewer dots) */
  glows: boolean;
}

/** Fine, non-clickable dust, so the clouds look denser */
interface Dust {
  cloud: number;
  ux: number;
  uy: number;
  uz: number;
  ox: number;
  oy: number;
  vx: number;
  vy: number;
  seed: number;
}

/** Dust grains per story and base amount per cloud */
const DUST_PER_STORY = 9;
const DUST_BASE = 90;

const PERSPECTIVE = 900;
const AUTO_ROTATION = 0.0005;
const BASE_TILT = 0.2;
const DRAG_FACTOR = 0.006;
const CLICK_TOLERANCE = 5;

@Component({
  selector: 'app-story-cloud',
  templateUrl: './story-cloud.html',
  styleUrl: './story-cloud.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { '(document:keydown.escape)': 'onEscape()' },
})
export class StoryCloud implements AfterViewInit, OnDestroy {
  readonly light = input(false);

  @ViewChild('stage', { static: true }) private stageRef!: ElementRef<HTMLElement>;
  @ViewChild('canvas', { static: true }) private canvasRef!: ElementRef<HTMLCanvasElement>;
  @ViewChildren('label') private labelRefs!: QueryList<ElementRef<HTMLButtonElement>>;
  @ViewChild('popupClose') private popupCloseRef?: ElementRef<HTMLButtonElement>;

  private readonly zone = inject(NgZone);
  private readonly api = inject(Api);

  protected readonly categories = CLOUD_CATEGORIES;
  /** ein Eintrag pro Punkt; eine Geschichte mit 2 Kategorien steht in beiden Wolken */
  protected readonly stories = signal<Story[]>([]);
  protected readonly source = signal<Source>('loading');

  protected readonly filter = signal<string | null>(null);
  protected readonly selected = signal<Story | null>(null);
  /** volle Geschichte zum geoeffneten Punkt (wird nachgeladen) */
  protected readonly detail = signal<StoryDetail | null>(null);
  protected readonly detailFailed = signal(false);
  protected readonly revealed = signal(false);
  protected readonly listView = signal(false);
  protected readonly listLimit = signal(20);

  protected readonly filtered = computed(() => {
    const f = this.filter();
    const all = this.stories();
    if (f) return all.filter((s) => s.category === f);
    // ohne Filter jede Geschichte nur einmal in der Liste
    const seen = new Set<number>();
    return all.filter((s) => !seen.has(s.id) && seen.add(s.id));
  });

  /** Anzahl Punkte pro Wolke (bestimmt die Groesse) */
  private counts: number[] = CLOUD_CATEGORIES.map(() => 0);
  private viewReady = false;

  constructor() {
    this.loadStories();
  }

  private dots: Dot[] = [];
  private dust: Dust[] = [];
  /** Animated state per cloud: visible (0..1) and in focus (0..1) */
  private clouds = CLOUD_CATEGORIES.map(() => ({ visible: 1, focus: 0, cx: 0, cy: 0, r: 0 }));
  private orbit = { yaw: 0, pitch: BASE_TILT, vYaw: AUTO_ROTATION, vPitch: 0 };
  private drag = { active: false, id: -1, startX: 0, startY: 0, lastX: 0, lastY: 0, moved: false };
  private hover = -1;
  private width = 0;
  private height = 0;
  private frame = 0;
  private visible = false;
  private flyIn = 0;
  private reducedMotion = false;
  private resizeObserver?: ResizeObserver;
  private intersectionObserver?: IntersectionObserver;
  private readonly unsubscribers: (() => void)[] = [];

  ngAfterViewInit(): void {
    if (typeof window === 'undefined' || typeof ResizeObserver === 'undefined') {
      return;
    }
    const motion = window.matchMedia('(prefers-reduced-motion: reduce)');
    this.reducedMotion = motion.matches;
    this.flyIn = this.reducedMotion ? 1 : 0;
    this.viewReady = true;
    this.dots = this.createDots();

    this.zone.runOutsideAngular(() => {
      const stage = this.stageRef.nativeElement;
      this.resizeObserver = new ResizeObserver(() => this.resize());
      this.resizeObserver.observe(stage);

      this.intersectionObserver = new IntersectionObserver(([entry]) => {
        this.visible = entry.isIntersecting;
        if (this.visible) {
          this.start();
        } else {
          cancelAnimationFrame(this.frame);
        }
      });
      this.intersectionObserver.observe(stage);

      const canvas = this.canvasRef.nativeElement;
      const position = (e: PointerEvent) => {
        const rect = canvas.getBoundingClientRect();
        return { x: e.clientX - rect.left, y: e.clientY - rect.top };
      };
      const press = (e: PointerEvent) => {
        if (e.button !== 0) return;
        this.drag = {
          active: true, id: e.pointerId, startX: e.clientX, startY: e.clientY,
          lastX: e.clientX, lastY: e.clientY, moved: false,
        };
        // touch: tapping only, swiping stays free for scrolling
        if (e.pointerType !== 'touch') {
          canvas.setPointerCapture(e.pointerId);
        }
      };
      const move = (e: PointerEvent) => {
        const { x, y } = position(e);
        if (this.drag.active && e.pointerId === this.drag.id) {
          if (Math.hypot(e.clientX - this.drag.startX, e.clientY - this.drag.startY) > CLICK_TOLERANCE) {
            this.drag.moved = true;
          }
          if (this.drag.moved && e.pointerType !== 'touch' && !this.reducedMotion) {
            const dx = e.clientX - this.drag.lastX;
            const dy = e.clientY - this.drag.lastY;
            this.orbit.yaw += dx * DRAG_FACTOR;
            this.orbit.pitch = Math.max(-1.3, Math.min(1.3, this.orbit.pitch - dy * DRAG_FACTOR));
            this.orbit.vYaw = dx * DRAG_FACTOR;
            this.orbit.vPitch = -dy * DRAG_FACTOR;
            canvas.style.cursor = 'grabbing';
          }
          this.drag.lastX = e.clientX;
          this.drag.lastY = e.clientY;
          return;
        }
        this.hover = this.findHit(x, y);
        canvas.style.cursor = this.hover >= 0 ? 'pointer' : 'grab';
        if (this.reducedMotion) this.draw(performance.now(), 0);
      };
      const release = (e: PointerEvent) => {
        if (!this.drag.active || e.pointerId !== this.drag.id) return;
        const wasClick = !this.drag.moved;
        this.drag.active = false;
        canvas.style.cursor = 'grab';
        if (wasClick) {
          const { x, y } = position(e);
          const hit = this.findHit(x, y);
          if (hit >= 0) {
            this.zone.run(() => this.open(this.dots[hit].story));
          }
        }
      };
      const leave = () => {
        if (!this.drag.active) this.hover = -1;
      };
      const reducedMotionChanged = () => {
        this.reducedMotion = motion.matches;
        this.flyIn = 1;
        this.start();
      };
      canvas.addEventListener('pointerdown', press);
      canvas.addEventListener('pointermove', move);
      canvas.addEventListener('pointerup', release);
      canvas.addEventListener('pointercancel', release);
      canvas.addEventListener('pointerleave', leave);
      motion.addEventListener('change', reducedMotionChanged);
      this.unsubscribers.push(
        () => canvas.removeEventListener('pointerdown', press),
        () => canvas.removeEventListener('pointermove', move),
        () => canvas.removeEventListener('pointerup', release),
        () => canvas.removeEventListener('pointercancel', release),
        () => canvas.removeEventListener('pointerleave', leave),
        () => motion.removeEventListener('change', reducedMotionChanged),
      );
    });
  }

  ngOnDestroy(): void {
    cancelAnimationFrame(this.frame);
    this.resizeObserver?.disconnect();
    this.intersectionObserver?.disconnect();
    this.unsubscribers.forEach((f) => f());
  }

  // ---------- Daten ----------

  /** Laedt alle veroeffentlichten Geschichten seitenweise; bei einem Fehler die Beispiele */
  private loadStories(collected: StorySummary[] = []): void {
    this.api.stories(MAX_PAGE_SIZE, collected.length).subscribe({
      next: (page) => {
        const all = [...collected, ...page.items];
        if (page.items.length && all.length < page.total) {
          this.loadStories(all); // naechste Seite
        } else {
          this.setStories(storiesFromApi(all), 'live');
        }
      },
      error: () => this.setStories(generateStories(), 'examples'),
    });
  }

  private setStories(stories: Story[], source: Source): void {
    this.stories.set(stories);
    this.source.set(source);
    this.counts = CLOUD_CATEGORIES.map((c) => stories.filter((s) => s.category === c.name).length);
    // Punkte neu erzeugen, falls die Wolke schon gezeichnet wird
    if (this.viewReady) {
      this.dots = this.createDots();
      this.start();
    }
  }

  // ---------- Interaction ----------

  protected selectCategory(name: string): void {
    this.filter.set(this.filter() === name ? null : name);
    this.listLimit.set(20);
    const s = this.selected();
    if (s && this.filter() && s.category !== this.filter()) {
      this.selected.set(null);
    }
    this.start();
  }

  protected showAll(): void {
    this.filter.set(null);
    this.listLimit.set(20);
    this.start();
  }

  protected open(s: Story): void {
    this.selected.set(s);
    this.revealed.set(false);
    this.detail.set(null);
    this.detailFailed.set(false);
    // volle Geschichte nachladen (die Liste liefert nur eine Vorschau)
    if (!s.example) {
      this.api.story(s.id).subscribe({
        next: (d) => {
          if (this.selected()?.id === d.id) this.detail.set(d);
        },
        error: () => this.detailFailed.set(true),
      });
    }
    this.start();
    // move focus into the popup, so keyboard and screen readers follow
    setTimeout(() => this.popupCloseRef?.nativeElement.focus());
  }

  protected close(): void {
    this.selected.set(null);
    this.start();
  }

  protected onEscape(): void {
    if (this.selected()) {
      this.close();
    } else if (this.filter()) {
      this.showAll();
    }
  }

  /** CSS color of a category */
  protected color(category: string): string {
    return categoryColor(category, this.light());
  }

  /** Datum aus dem Backend (YYYY-MM-DD) deutsch anzeigen */
  protected formatDate(iso: string): string {
    const [y, m, d] = iso.split('-');
    return `${d}.${m}.${y}`;
  }

  /** Zusatzangaben der geoeffneten Geschichte als kurze Liste */
  protected facts(d: StoryDetail): string[] {
    return [
      d.ongoing === true ? 'dauert noch an' : d.time_since ? `liegt ${d.time_since} zurück` : null,
      d.frequency,
      d.only_digital === false ? 'auch analoge Gewalt' : null,
      d.platforms.length ? d.platforms.join(', ') : null,
    ].filter((f): f is string => !!f);
  }

  // ---------- Clouds ----------

  private createDots(): Dot[] {
    const gauss = () => {
      const u = 1 - Math.random();
      return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * Math.random());
    };
    const clusters = CLOUD_CATEGORIES.map(() =>
      Array.from({ length: 2 + Math.floor(Math.random() * 3) }, () => ({
        x: gauss() * 0.25,
        y: gauss() * 0.25,
        z: gauss() * 0.25,
        spread: 0.28 + Math.random() * 0.15,
      })),
    );
    const flyInX = () => (this.reducedMotion ? 0 : (Math.random() - 0.5) * 1400);
    const flyInY = () => (this.reducedMotion ? 0 : (Math.random() - 0.5) * 700);

    this.dust = [];
    CLOUD_CATEGORIES.forEach((_, cloud) => {
      const count = DUST_BASE + this.counts[cloud] * DUST_PER_STORY;
      for (let i = 0; i < count; i++) {
        const b = clusters[cloud][Math.floor(Math.random() * clusters[cloud].length)];
        // dust spreads a bit wider than the stories, the edge frays
        const spread = b.spread * (Math.random() < 0.15 ? 2.2 : 1.15);
        this.dust.push({
          cloud,
          ux: b.x + gauss() * spread,
          uy: b.y + gauss() * spread,
          uz: b.z + gauss() * spread,
          ox: flyInX(),
          oy: flyInY(),
          vx: 0,
          vy: 0,
          seed: Math.random() * Math.PI * 2,
        });
      }
    });

    return this.stories().map((s) => {
      const cloud = CLOUD_CATEGORIES.findIndex((c) => c.name === s.category);
      const b = clusters[cloud][Math.floor(Math.random() * clusters[cloud].length)];
      const spread = Math.random() < 0.08 ? b.spread * 2 : b.spread;
      return {
        story: s,
        cloud,
        ux: b.x + gauss() * spread,
        uy: b.y + gauss() * spread,
        uz: b.z + gauss() * spread,
        ox: this.reducedMotion ? 0 : (Math.random() - 0.5) * 1400,
        oy: this.reducedMotion ? 0 : (Math.random() - 0.5) * 700,
        vx: 0,
        vy: 0,
        sx: -999,
        sy: -999,
        size: 0,
        visible: 1,
        seed: Math.random() * Math.PI * 2,
        glows: Math.random() < GLOW_SHARE * 2,
      };
    });
  }

  private resize(): void {
    const canvas = this.canvasRef.nativeElement;
    const rect = this.stageRef.nativeElement.getBoundingClientRect();
    this.width = rect.width;
    this.height = rect.height;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = Math.round(this.width * dpr);
    canvas.height = Math.round(this.height * dpr);
    canvas.getContext('2d')?.setTransform(dpr, 0, 0, dpr, 0, 0);
    this.start();
  }

  private findHit(x: number, y: number): number {
    let best = -1;
    let bestDistance = Infinity;
    this.dots.forEach((p, i) => {
      if (p.visible < 0.5) return;
      const distance = Math.hypot(p.sx - x, p.sy - y);
      if (distance < p.size + 8 && distance < bestDistance) {
        best = i;
        bestDistance = distance;
      }
    });
    return best;
  }

  private start(): void {
    if (!this.visible || typeof requestAnimationFrame === 'undefined') return;
    cancelAnimationFrame(this.frame);
    let last = performance.now();
    const step = (now: number) => {
      const dt = Math.min((now - last) / 16.667, 2);
      last = now;
      const animating = this.draw(now, dt);
      if (this.visible && (!this.reducedMotion || animating)) {
        this.frame = requestAnimationFrame(step);
      }
    };
    this.frame = requestAnimationFrame(step);
  }

  /** Draws one frame; returns whether transitions are still running (for reduced motion) */
  private draw(now: number, dt: number): boolean {
    const ctx = this.canvasRef.nativeElement.getContext('2d');
    if (!ctx || !this.width) return false;
    ctx.clearRect(0, 0, this.width, this.height);

    const t = this.reducedMotion ? 0 : now / 1000;
    this.flyIn = Math.min(1, this.flyIn + dt / 120);
    const spring = (1 - Math.pow(1 - this.flyIn, 3)) * 0.022;

    // Orbit
    const o = this.orbit;
    if (!this.drag.active && !this.reducedMotion) {
      o.vYaw += (AUTO_ROTATION - o.vYaw) * (1 - Math.pow(0.965, dt));
      o.vPitch *= Math.pow(0.94, dt);
      o.yaw += o.vYaw * dt;
      o.pitch = Math.max(-1.3, Math.min(1.3, o.pitch + o.vPitch * dt));
      o.pitch += (BASE_TILT - o.pitch) * 0.012 * dt;
    }
    const sinY = Math.sin(o.yaw);
    const cosY = Math.cos(o.yaw);
    const sinP = Math.sin(o.pitch);
    const cosP = Math.cos(o.pitch);

    // Scale: the desktop layout is designed for a width of 1240 px
    const scaleX = Math.min(1, this.width / 1240);
    const scale = Math.max(0.55, scaleX);
    const mx = this.width / 2;
    const my = this.height / 2;

    // Filter transition
    const filter = this.filter();
    let animating = false;
    const speed = this.reducedMotion ? 1 : 1 - Math.pow(0.9, dt);
    const positions = CLOUD_CATEGORIES.map((c, i) => {
      const w = this.clouds[i];
      const targetVisible = !filter || filter === c.name ? 1 : 0;
      const targetFocus = filter === c.name ? 1 : 0;
      w.visible += (targetVisible - w.visible) * speed;
      w.focus += (targetFocus - w.focus) * speed;
      if (Math.abs(targetVisible - w.visible) > 0.01 || Math.abs(targetFocus - w.focus) > 0.01) animating = true;

      const baseR = (34 + Math.sqrt(this.counts[i]) * 11) * scale;
      const r = baseR * (1 + w.focus * (Math.min(this.height * 0.36, 230) / baseR - 1));
      // move to the center when in focus
      const ox = c.x * scaleX * 0.95 * (1 - w.focus);
      const oy = c.y * scale * (1 - w.focus);
      const oz = c.z * scale * (1 - w.focus);
      const x1 = ox * cosY + oz * sinY;
      const z1 = -ox * sinY + oz * cosY;
      const y2 = oy * cosP - z1 * sinP;
      const z2 = oy * sinP + z1 * cosP;
      const perspective = PERSPECTIVE / (PERSPECTIVE - z2);
      w.cx = mx + x1 * perspective;
      w.cy = my + y2 * perspective;
      w.r = r * perspective;
      return { x: x1, y: y2, z: z2, r };
    });

    const light = this.light();
    const colors = CLOUD_CATEGORIES.map((c) => categoryRgb(c.name, light));
    const selected = this.selected();
    const drift = this.reducedMotion ? 0 : 1.4;

    // dust first, so the story dots lie on top
    for (const s of this.dust) {
      const w = this.clouds[s.cloud];
      if (w.visible < 0.02) continue;
      const l = positions[s.cloud];
      const x1 = s.ux * cosY + s.uz * sinY;
      const z1 = -s.ux * sinY + s.uz * cosY;
      const y2 = s.uy * cosP - z1 * sinP;
      const z2 = s.uy * sinP + z1 * cosP;
      const perspective = PERSPECTIVE / (PERSPECTIVE - (l.z + z2 * l.r));
      if (!this.reducedMotion) {
        s.vx = (s.vx - s.ox * spring * dt) * Math.pow(0.88, dt);
        s.vy = (s.vy - s.oy * spring * dt) * Math.pow(0.88, dt);
        s.ox += s.vx * dt;
        s.oy += s.vy * dt;
      }
      const sx = mx + (l.x + x1 * l.r) * perspective + s.ox + Math.sin(t * 0.6 + s.seed) * drift;
      const sy = my + (l.y + y2 * l.r) * perspective + s.oy + Math.cos(t * 0.45 + s.seed * 1.7) * drift;
      const front = Math.max(0, Math.min(1, (z2 + 1) / 2));
      const size = (0.9 + front * 0.9) * perspective;
      ctx.fillStyle = `rgba(${colors[s.cloud]},${(0.18 + front * 0.42) * w.visible})`;
      ctx.fillRect(sx, sy, size, size);
    }

    this.dots.forEach((p, i) => {
      const w = this.clouds[p.cloud];
      const l = positions[p.cloud];
      p.visible = w.visible;
      if (w.visible < 0.02) {
        p.sx = p.sy = -999;
        return;
      }
      const x1 = p.ux * cosY + p.uz * sinY;
      const z1 = -p.ux * sinY + p.uz * cosY;
      const y2 = p.uy * cosP - z1 * sinP;
      const z2 = p.uy * sinP + z1 * cosP;
      const perspective = PERSPECTIVE / (PERSPECTIVE - (l.z + z2 * l.r));

      if (!this.reducedMotion) {
        p.vx += -p.ox * spring * dt;
        p.vy += -p.oy * spring * dt;
        p.vx *= Math.pow(0.88, dt);
        p.vy *= Math.pow(0.88, dt);
        p.ox += p.vx * dt;
        p.oy += p.vy * dt;
      }
      p.sx = mx + (l.x + x1 * l.r) * perspective + p.ox + Math.sin(t * 0.7 + p.seed) * drift;
      p.sy = my + (l.y + y2 * l.r) * perspective + p.oy + Math.cos(t * 0.55 + p.seed * 1.7) * drift;

      const front = Math.max(0, Math.min(1, (z2 + 1) / 2));
      // alle Punkte der geoeffneten Geschichte hervorheben (sie kann in mehreren Wolken liegen)
      const highlighted = i === this.hover || (!!selected && p.story.id === selected.id);
      p.size = (1.8 + front * 1.8) * perspective * (highlighted ? 1.7 : 1);
      const color = colors[p.cloud];

      ctx.beginPath();
      ctx.arc(p.sx, p.sy, p.size, 0, Math.PI * 2);
      ctx.fillStyle = `rgba(${color},${(0.35 + front * 0.65) * w.visible})`;
      ctx.fill();

      // selective shimmer; the dot under the mouse and the open story always glow
      const shine = highlighted ? 1 : p.glows ? shimmer(t, p.seed) * (0.4 + front * 0.6) : 0;
      drawGlow(ctx, p.sx, p.sy, 8 + p.size * 4, color, shine * w.visible, !this.light());

      if (highlighted) {
        ctx.beginPath();
        ctx.arc(p.sx, p.sy, p.size + 5, 0, Math.PI * 2);
        ctx.strokeStyle = `rgba(${color},0.9)`;
        ctx.lineWidth = 1.5;
        ctx.stroke();
      }
    });

    // category names above the clouds
    this.labelRefs?.forEach((ref, i) => {
      const w = this.clouds[i];
      const el = ref.nativeElement;
      el.style.transform = `translate(${w.cx}px, ${w.cy - w.r * 0.75}px) translate(-50%, -100%)`;
      el.style.opacity = String(w.visible);
      el.style.visibility = w.visible < 0.05 ? 'hidden' : 'visible';
      el.tabIndex = w.visible < 0.5 ? -1 : 0;
    });

    return animating;
  }
}
