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
import { GLOW_SHARE, shimmer, drawGlow } from '../glow';

/**
 * Rotating 3D cluster of particle spheres for the hero section.
 * - The whole cluster auto-rotates; click and drag rotates it via orbit control,
 *   after letting go it spins out with inertia and returns to auto-rotation.
 * - When the mouse comes close, dots are pushed away and spring back
 *   (physics from the Figma code layer "Sichtbar · Partikel-Bubbles").
 */

type Color = 'purple' | 'mint' | 'coral';

interface Sphere {
  color: Color;
  /** Diameter, distance to the right edge and from the top (px, from Figma) */
  size: number;
  right: number;
  top: number;
  /** Depth in the cluster (px, positive = towards the front) */
  z: number;
}

interface Dot {
  sphere: number;
  // position on the unit sphere
  ux: number;
  uy: number;
  uz: number;
  // displacement by the mouse (screen coordinates)
  ox: number;
  oy: number;
  vx: number;
  vy: number;
  // last drawn position
  sx: number;
  sy: number;
  seed: number;
  /** only a few dots glow */
  glows: boolean;
}

const COLORS: Record<'dark' | 'light', Record<Color, string>> = {
  dark: { purple: '169,149,255', mint: '121,219,193', coral: '255,130,100' },
  light: { purple: '139,116,240', mint: '31,150,115', coral: '229,83,46' },
};

const DESKTOP: Sphere[] = [
  { color: 'purple', size: 249, right: -71, top: 450, z: 40 },
  { color: 'mint', size: 112, right: 283, top: 128, z: -120 },
  { color: 'coral', size: 210, right: -121, top: 716, z: 90 },
  { color: 'mint', size: 224, right: 163, top: 592, z: -40 },
  { color: 'purple', size: 103, right: 97, top: 777, z: 140 },
  { color: 'mint', size: 144, right: 156, top: 407, z: -90 },
];

const MOBILE: Sphere[] = [
  { color: 'purple', size: 173, right: -44, top: 610, z: 30 },
  { color: 'mint', size: 86, right: -39, top: 557, z: -70 },
  { color: 'coral', size: 104, right: 76, top: 760, z: 60 },
  { color: 'mint', size: 82, right: -38, top: 776, z: -40 },
];

const MOUSE_RADIUS = 120;
const PERSPECTIVE = 700;
/** Auto-rotation (rad per frame at 60 fps) */
const AUTO_ROTATION = 0.0012;
/** Base tilt of the cluster */
const BASE_TILT = 0.25;
/** Rotation per pixel of mouse movement */
const DRAG_FACTOR = 0.006;

@Component({
  selector: 'app-particle-bubbles',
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
export class ParticleBubbles implements AfterViewInit, OnDestroy {
  /** Light mode: darker dot colors */
  readonly light = input(false);

  @ViewChild('canvas', { static: true }) private canvasRef!: ElementRef<HTMLCanvasElement>;

  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);
  private readonly zone = inject(NgZone);

  private spheres: Sphere[] = [];
  private dots: Dot[] = [];
  private width = 0;
  private height = 0;
  private frame = 0;
  private visible = true;
  private flyIn = 0;
  private reducedMotion = false;
  private mouse = { x: -9999, y: -9999, active: false };
  /** Dragging the whole picture with the mouse */
  private drag = { active: false, id: -1, lastX: 0, lastY: 0 };
  /** Orbit: yaw (around the vertical axis) and pitch, with velocities */
  private orbit = { yaw: 0, pitch: BASE_TILT, vYaw: AUTO_ROTATION, vPitch: 0 };
  /** last drawn centers and radii, for hit testing */
  private centers: { cx: number; cy: number; r: number }[] = [];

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

    this.zone.runOutsideAngular(() => {
      this.resizeObserver = new ResizeObserver(() => this.build());
      this.resizeObserver.observe(this.host.nativeElement);

      this.intersectionObserver = new IntersectionObserver(([entry]) => {
        this.visible = entry.isIntersecting;
        if (this.visible) {
          this.start();
        }
      });
      this.intersectionObserver.observe(this.host.nativeElement);

      // the canvas itself lets clicks through, so track the mouse on the section
      const area = this.host.nativeElement.parentElement ?? this.host.nativeElement;
      const move = (e: PointerEvent) => {
        const rect = this.host.nativeElement.getBoundingClientRect();
        this.mouse = { x: e.clientX - rect.left, y: e.clientY - rect.top, active: true };

        if (this.drag.active && e.pointerId === this.drag.id) {
          const dx = e.clientX - this.drag.lastX;
          const dy = e.clientY - this.drag.lastY;
          this.drag.lastX = e.clientX;
          this.drag.lastY = e.clientY;
          // rotation follows the mouse: dragging to the right turns the front to the right
          this.orbit.yaw += dx * DRAG_FACTOR;
          this.orbit.pitch = Math.max(-1.3, Math.min(1.3, this.orbit.pitch - dy * DRAG_FACTOR));
          this.orbit.vYaw = dx * DRAG_FACTOR;
          this.orbit.vPitch = -dy * DRAG_FACTOR;
        } else {
          area.style.cursor = this.hitsSphere(this.mouse.x, this.mouse.y) ? 'grab' : '';
        }
      };
      const press = (e: PointerEvent) => {
        move(e);
        // touch stays free for scrolling; drag only on a sphere
        if (this.reducedMotion || e.pointerType === 'touch' || e.button !== 0) return;
        if ((e.target as HTMLElement).closest('a, button, input, textarea')) return;
        if (!this.hitsSphere(this.mouse.x, this.mouse.y)) return;
        e.preventDefault();
        this.drag = { active: true, id: e.pointerId, lastX: e.clientX, lastY: e.clientY };
        area.setPointerCapture(e.pointerId);
        area.style.cursor = 'grabbing';
      };
      const release = (e: PointerEvent) => {
        if (!this.drag.active || e.pointerId !== this.drag.id) return;
        this.drag.active = false;
        area.releasePointerCapture?.(e.pointerId);
        area.style.cursor = 'grab';
      };
      const leave = () => {
        if (!this.drag.active) this.mouse.active = false;
      };
      const reducedMotionChanged = () => {
        this.reducedMotion = motion.matches;
        this.flyIn = 1;
        this.start();
      };
      area.addEventListener('pointermove', move);
      area.addEventListener('pointerdown', press);
      area.addEventListener('pointerup', release);
      area.addEventListener('pointercancel', release);
      area.addEventListener('pointerleave', leave);
      motion.addEventListener('change', reducedMotionChanged);
      this.unsubscribers.push(
        () => area.removeEventListener('pointermove', move),
        () => area.removeEventListener('pointerdown', press),
        () => area.removeEventListener('pointerup', release),
        () => area.removeEventListener('pointercancel', release),
        () => area.removeEventListener('pointerleave', leave),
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

  private build(): void {
    const canvas = this.canvasRef.nativeElement;
    const rect = this.host.nativeElement.getBoundingClientRect();
    this.width = rect.width;
    this.height = rect.height;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = Math.round(this.width * dpr);
    canvas.height = Math.round(this.height * dpr);
    canvas.getContext('2d')?.setTransform(dpr, 0, 0, dpr, 0, 0);

    const layout = this.width <= 900 ? MOBILE : DESKTOP;
    if (layout !== this.spheres) {
      this.spheres = layout;
      this.dots = this.createDots();
    }
    this.start();
  }

  /**
   * Point clouds instead of perfect spheres: every cloud consists of several
   * irregular clusters with a soft, fraying edge.
   * Coordinates are relative to the radius (1 = sphere edge).
   */
  private createDots(): Dot[] {
    const dots: Dot[] = [];
    const gauss = () => {
      // Box-Muller: normally distributed random number
      const u = 1 - Math.random();
      return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * Math.random());
    };
    this.spheres.forEach((sphere, index) => {
      const r = sphere.size / 2;
      const count = Math.round(r * r * 0.16);
      // 3 to 5 clusters per cloud, randomly spread around the center
      const clusters = Array.from({ length: 3 + Math.floor(Math.random() * 3) }, () => ({
        x: gauss() * 0.28,
        y: gauss() * 0.28,
        z: gauss() * 0.28,
        spread: 0.25 + Math.random() * 0.2,
      }));
      for (let i = 0; i < count; i++) {
        const b = clusters[Math.floor(Math.random() * clusters.length)];
        // single outliers make the edge fray
        const spread = Math.random() < 0.06 ? b.spread * 2.2 : b.spread;
        dots.push({
          sphere: index,
          ux: b.x + gauss() * spread,
          uy: b.y + gauss() * spread,
          uz: b.z + gauss() * spread,
          // during the fly-in the dots start scattered
          ox: this.reducedMotion ? 0 : (Math.random() - 0.5) * this.width,
          oy: this.reducedMotion ? 0 : (Math.random() - 0.5) * this.height,
          vx: 0,
          vy: 0,
          sx: 0,
          sy: 0,
          seed: Math.random() * Math.PI * 2,
          glows: Math.random() < GLOW_SHARE,
        });
      }
    });
    return dots;
  }

  private hitsSphere(x: number, y: number): boolean {
    return this.centers.some(({ cx, cy, r }) => (x - cx) ** 2 + (y - cy) ** 2 < (r * 1.1) ** 2);
  }

  private start(): void {
    cancelAnimationFrame(this.frame);
    let last = performance.now();
    const step = (now: number) => {
      const dt = Math.min((now - last) / 16.667, 2);
      last = now;
      this.draw(now, dt);
      if (this.visible && !this.reducedMotion) {
        this.frame = requestAnimationFrame(step);
      }
    };
    this.frame = requestAnimationFrame(step);
  }

  private draw(now: number, dt: number): void {
    const ctx = this.canvasRef.nativeElement.getContext('2d');
    if (!ctx) {
      return;
    }
    ctx.clearRect(0, 0, this.width, this.height);

    const t = this.reducedMotion ? 0 : now / 1000;
    this.flyIn = Math.min(1, this.flyIn + dt / 120);
    const spring = (1 - Math.pow(1 - this.flyIn, 3)) * 0.022;

    // Orbit: after letting go, spin out with inertia, then back to auto-rotation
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

    // pivot: center of all spheres
    const positions = this.spheres.map((s) => ({ x: this.width - s.right - s.size / 2, y: s.top + s.size / 2, z: s.z }));
    const mx = positions.reduce((a, l) => a + l.x, 0) / positions.length;
    const my = positions.reduce((a, l) => a + l.y, 0) / positions.length;

    const state = this.spheres.map((s, i) => {
      const r = s.size / 2;
      const direction = i % 2 === 0 ? 1 : -1;
      // position relative to the pivot, with a slight float
      const ox = positions[i].x - mx + Math.sin(t * 0.35 + i * 1.7) * 10;
      const oy = positions[i].y - my + Math.cos(t * 0.29 + i * 2.3) * 12;
      const oz = positions[i].z;
      // cluster rotation: yaw around y, then pitch around x
      const x1 = ox * cosY + oz * sinY;
      const z1 = -ox * sinY + oz * cosY;
      const y2 = oy * cosP - z1 * sinP;
      const z2 = oy * sinP + z1 * cosP;
      const own = t * 0.08 * direction + i;
      return {
        r,
        x: x1,
        y: y2,
        z: z2,
        sinO: Math.sin(own),
        cosO: Math.cos(own),
        color: COLORS[this.light() ? 'light' : 'dark'][s.color],
      };
    });

    this.centers = state.map((s) => {
      const perspective = PERSPECTIVE / (PERSPECTIVE - s.z);
      return { cx: mx + s.x * perspective, cy: my + s.y * perspective, r: s.r * perspective };
    });

    for (const p of this.dots) {
      const s = state[p.sphere];

      // the sphere's own rotation, then the same cluster rotation
      const ex = p.ux * s.cosO + p.uz * s.sinO;
      const ez = -p.ux * s.sinO + p.uz * s.cosO;
      const x1 = ex * cosY + ez * sinY;
      const z1 = -ex * sinY + ez * cosY;
      const y2 = p.uy * cosP - z1 * sinP;
      const z2 = p.uy * sinP + z1 * cosP;

      const perspective = PERSPECTIVE / (PERSPECTIVE - (s.z + z2 * s.r));
      const bx = mx + (s.x + x1 * s.r) * perspective;
      const by = my + (s.y + y2 * s.r) * perspective;

      if (!this.reducedMotion) {
        // the mouse pushes dots away, a spring pulls them back
        if (this.mouse.active && !this.drag.active) {
          const dx = p.sx - this.mouse.x;
          const dy = p.sy - this.mouse.y;
          const distance = Math.sqrt(dx * dx + dy * dy) || 1;
          if (distance < MOUSE_RADIUS) {
            const force = Math.pow((MOUSE_RADIUS - distance) / MOUSE_RADIUS, 1.6) * 3.8;
            p.vx += (dx / distance) * force * dt;
            p.vy += (dy / distance) * force * dt;
          }
        }
        p.vx += -p.ox * spring * dt;
        p.vy += -p.oy * spring * dt;
        p.vx *= Math.pow(0.88, dt);
        p.vy *= Math.pow(0.88, dt);
        p.ox += p.vx * dt;
        p.oy += p.vy * dt;
      }

      // slow drift of every dot, so the clouds feel alive
      const drift = this.reducedMotion ? 0 : 1.6;
      p.sx = bx + p.ox + Math.sin(t * 0.7 + p.seed) * drift;
      p.sy = by + p.oy + Math.cos(t * 0.55 + p.seed * 1.7) * drift;

      // brighter and larger in front, paler at the back
      const front = Math.max(0, Math.min(1, (z2 + 1) / 2));
      const size = (1 + front * 1.3) * perspective;
      ctx.fillStyle = `rgba(${s.color},${0.18 + front * 0.82})`;
      ctx.fillRect(p.sx, p.sy, size, size);
      if (p.glows) {
        const h = size / 2;
        drawGlow(ctx, p.sx + h, p.sy + h, 5 + size * 4, s.color, shimmer(t, p.seed) * (0.4 + front * 0.6), !this.light());
      }
    }
  }
}
