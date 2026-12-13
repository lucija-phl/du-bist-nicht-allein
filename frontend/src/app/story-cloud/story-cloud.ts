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
  effect,
  inject,
  input,
  signal,
  untracked,
} from '@angular/core';
import { Observable, Subscription, forkJoin, map } from 'rxjs';
import {
  Story, CLOUD_CATEGORIES, generateStories, categoryColor, categoryRgb, formatDate, storiesFromApi, storyFacts,
} from '../story-data';
import { GLOW_SHARE, shimmer, drawGlow } from '../glow';
import { Api, CloudFilters, CloudPoint, Options, StoryDetail } from '../api';
import {
  Cluster, DIMENSIONS, DimKey, Group2Key, LOCAL_DIMS, MULTI_VALUE, ONGOING_VALUE,
  StoryTag, buildClusters, categoryKey, dimensionValues, groupsOf, percent, storyOrder, storyTagsFor,
  subcategoryValues, valuesFromOptions,
} from './cloud-groups';
import { ColorBlob, Point3, categoryPosition, colorBlobs, gridPositions } from './cloud-layout';
import { ListSection, StoryListView } from './story-list';
import { Typewriter, prefersReducedMotion } from './typewriter';

/** Ansicht: Punktwolke oder Liste (beide zeigen dieselben Gruppen) */
type View = 'wolke' | 'liste';

/** Liste: so viele Geschichten je Gruppe in der Uebersicht, in einer Gruppe und je Untergruppe */
const LIST_OVERVIEW = 3;
const LIST_SINGLE = 20;
const LIST_SUBGROUP = 6;

/** Ladezustand der Geschichten: laden, echte Daten oder Beispiele (Backend nicht erreichbar) */
type Source = 'loading' | 'live' | 'examples';

/**
 * Geschichten als 3D-Punktwolken in zwei Ebenen.
 * - Ebene 1: Cluster nach einer Dimension ("Gruppieren nach", Standard: Gewaltform).
 * - Klick auf ein Cluster (Label oder Punktflaeche) oeffnet Ebene 2: das Cluster fuellt die Flaeche
 *   und kann noch einmal gruppiert werden. Klick auf ein Untercluster hebt es hervor,
 *   Klick auf einen einzelnen Punkt oeffnet die Geschichte.
 * - Punktfarbe ist immer die Gewaltform; eine Geschichte mit 2 Gewaltformen hat 2 Punkte.
 * - Jede Auspraegung ist ein eigenes Cluster. Keine absoluten Zahlen; ausserhalb der Gruppierung
 *   nach Gewaltform zeigt jedes Label seinen Anteil in Prozent.
 * - Zustand steht in der URL (?gruppe=alter&auswahl=14-17&gruppe2=plattform), Zurueck funktioniert.
 * - Ziehen dreht den Haufen (Orbit), danach Auslaufen mit Schwung und wieder Eigendrehung.
 */

/** Was gerade gezeigt wird: Ebene, Dimension und die Cluster dazu */
interface Scene {
  level: 1 | 2;
  dim: Group2Key;
  clusters: Cluster[];
  layout: 'category' | 'grid' | 'fill';
  /** Gewaltformen (Kuerzel), die ueberhaupt gezeigt werden (Ebene 2 einer Gewaltform/Unterkategorie), sonst null */
  base: Set<string> | null;
  /** Dimension der Cluster, falls sie die Farbe festlegt (Gewaltform, Unterkategorie), sonst null */
  colorDim: DimKey | null;
}

/** Animierter Zustand eines Clusters */
interface ClusterState {
  cluster: Cluster;
  pos: Point3;
  /** Grundradius im Desktop-Massstab */
  baseR: number;
  /** Ebene 2 ohne Untergruppen: das Cluster fuellt die Flaeche */
  fill: boolean;
  // zuletzt gezeichnet (Bildschirm)
  cx: number;
  cy: number;
  r: number;
  /** Einblenden 0..1 */
  appear: number;
  /** Abdunkeln 0..1 (anderes Untercluster ist hervorgehoben) */
  dim: number;
}

interface Dot {
  id: number;
  category: string;
  state: ClusterState;
  ux: number;
  uy: number;
  uz: number;
  // Versatz zur Zielposition (Bildschirm); die Feder zieht ihn auf 0
  ox: number;
  oy: number;
  vx: number;
  vy: number;
  /** alte Bildschirmposition nach einem Wechsel: daraus wird im naechsten Bild der Versatz */
  from: { x: number; y: number } | null;
  // zuletzt gezeichnet
  sx: number;
  sy: number;
  size: number;
  alpha: number;
  seed: number;
  /** nur wenige Geschichten leuchten (doppelter Anteil, weil es weniger Punkte sind) */
  glows: boolean;
}

/** Punkt, der nach einem Wechsel ausgeblendet wird (bleibt an seiner letzten Stelle) */
interface LeavingDot {
  x: number;
  y: number;
  size: number;
  category: string;
  alpha: number;
}

/** Feiner, nicht klickbarer Staub, damit die Wolken dichter wirken */
interface Dust {
  state: ClusterState;
  category: string;
  ux: number;
  uy: number;
  uz: number;
  ox: number;
  oy: number;
  vx: number;
  vy: number;
  alpha: number;
  seed: number;
}

/** Staubkoerner pro Punkt und Grundmenge pro Cluster */
const DUST_PER_STORY = 9;
const DUST_BASE = 90;

const PERSPECTIVE = 900;
const AUTO_ROTATION = 0.0005;
const BASE_TILT = 0.2;
const DRAG_FACTOR = 0.006;
const CLICK_TOLERANCE = 5;
/** Breite der Seitenspalte einer Gewaltform und ab welcher Breite sie neben der Wolke steht */
const INFO_WIDTH = 380;
const INFO_BREAKPOINT = 900;
/** Dauer der Ueberblendung der Texte in der Karte (ms, wie in story-cloud.scss) */
const TEXT_FADE_MS = 900;
/**
 * Federkraft, mit der Punkte an ihren Platz gezogen werden: beim ersten Einfliegen kraeftig,
 * beim Neusortieren (andere Gruppierung oder Ebene) weicher, damit man den Weg verfolgen kann
 */
const FLY_IN_SPRING = 0.022;
const REGROUP_SPRING = 0.005;

/** Filter-Parameter der API je Dimension */
const DIM_PARAM: Partial<Record<DimKey, keyof CloudFilters>> = {
  alter: 'age_group_id',
  geschlecht: 'gender_id',
  plattform: 'platform_id',
  beziehung: 'perpetrator_relation_id',
};

@Component({
  selector: 'app-story-cloud',
  templateUrl: './story-cloud.html',
  styleUrl: './story-cloud.scss',
  imports: [StoryListView],
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { '(document:keydown.escape)': 'onEscape()' },
})
export class StoryCloud implements AfterViewInit, OnDestroy {
  readonly light = input(false);

  @ViewChild('stage', { static: true }) private stageRef!: ElementRef<HTMLElement>;
  @ViewChild('canvas', { static: true }) private canvasRef!: ElementRef<HTMLCanvasElement>;
  @ViewChildren('label') private labelRefs!: QueryList<ElementRef<HTMLElement>>;
  @ViewChild('popupClose') private popupCloseRef?: ElementRef<HTMLButtonElement>;
  @ViewChild('crumbBack') private crumbBackRef?: ElementRef<HTMLButtonElement>;
  @ViewChild('infoCard') private infoCardRef?: ElementRef<HTMLElement>;

  private readonly zone = inject(NgZone);
  private readonly api = inject(Api);
  private readonly host = inject(ElementRef<HTMLElement>);

  protected readonly categories = CLOUD_CATEGORIES;
  /** ein Eintrag pro Gewaltform einer Geschichte (2 Gewaltformen = 2 Eintraege) */
  protected readonly stories = signal<Story[]>([]);
  protected readonly source = signal<Source>('loading');

  protected readonly selected = signal<Story | null>(null);
  /** volle Geschichte zum geoeffneten Punkt (wird nachgeladen) */
  protected readonly detail = signal<StoryDetail | null>(null);
  protected readonly detailFailed = signal(false);
  /** Ansage fuer Screenreader beim Wechsel von Ebene oder Gruppierung */
  protected readonly announcement = signal('');

  // ---------- Gruppierung und Ebenen ----------

  protected readonly dimensions = DIMENSIONS;
  protected readonly group1 = signal<DimKey>('gewaltform');
  /** Kuerzel des Clusters auf Ebene 1, das gerade geoeffnet ist (Ebene 2) */
  protected readonly selection = signal<string | null>(null);
  protected readonly group2 = signal<Group2Key>('keine');
  /** hervorgehobenes Untercluster auf Ebene 2 (Liste darunter) */
  protected readonly highlight = signal<string | null>(null);
  /** Werte pro Geschichte je Dimension (id -> Kuerzel), nachgeladen ueber gefilterte Anfragen */
  private readonly dimData = signal<Partial<Record<DimKey, Map<number, string[]>>>>({});
  private readonly dimLoading = new Set<DimKey>();
  protected readonly dimFailed = signal(false);

  /** Antworten aus GET /options; null, solange nicht geladen */
  protected readonly options = signal<Options | null>(null);

  /** Gewaltformen je Geschichte */
  private readonly categoriesById = computed(() => {
    const m = new Map<number, string[]>();
    for (const s of this.stories()) {
      if (!m.has(s.id)) m.set(s.id, []);
      m.get(s.id)!.push(s.category);
    }
    return m;
  });

  /** alle Geschichten-IDs nach dem Filtern (jede nur einmal) */
  private readonly allIds = computed(() => [...this.categoriesById().keys()]);

  /** Gruppierung geht nur bei echten Daten, nicht bei Beispielen */
  protected readonly canGroup = computed(() => this.source() === 'live' && this.options() !== null);

  /** Weicht die Ansicht von der Startansicht ab? Dann gibt es "Filter zuruecksetzen". */
  protected readonly changed = computed(
    () => this.group1() !== 'gewaltform' || this.selection() !== null || this.group2() !== 'keine' || this.highlight() !== null,
  );

  /** Auswahl fuer "Gruppieren nach": auf Ebene 2 "keine" und alles ausser der Dimension von Ebene 1 */
  protected readonly groupChoices = computed<{ key: Group2Key; label: string }[]>(() => {
    if (!this.activeCluster()) return DIMENSIONS;
    const g1 = this.group1();
    // innerhalb einer Unterkategorie ist die Gewaltform schon klar
    const skip = new Set<DimKey>(g1 === 'unterkategorie' ? [g1, 'gewaltform'] : [g1]);
    return [{ key: 'keine', label: 'keine' }, ...DIMENSIONS.filter((d) => !skip.has(d.key))];
  });

  /** Unterkategorien je Geschichte (Namen) */
  private readonly subcategoriesById = computed(() => {
    const m = new Map<number, string[]>();
    for (const s of this.stories()) if (!m.has(s.id)) m.set(s.id, s.subcategories);
    return m;
  });

  /** Kuerzel einer Unterkategorie -> Name ihrer Oberkategorie (fuer die Farbe) */
  private readonly subParent = computed(
    () => new Map(subcategoryValues(this.options()).map((v) => [v.key, v.parent])),
  );

  /** Cluster auf Ebene 1 (null, solange die Werte der Dimension noch laden) */
  protected readonly level1Clusters = computed(() => this.clustersFor(this.group1(), this.allIds()));

  /** geoeffnetes Cluster (Ebene 2); verborgene Cluster lassen sich nicht oeffnen */
  protected readonly activeCluster = computed(() => {
    const key = this.selection();
    return this.level1Clusters()?.find((c) => c.key === key) ?? null;
  });

  /** Untercluster auf Ebene 2 */
  private readonly level2Clusters = computed(() => {
    const active = this.activeCluster();
    const g2 = this.group2();
    if (!active) return null;
    if (g2 === 'keine') return [active];
    // innerhalb einer Gewaltform nur deren eigene Unterkategorien
    const parents =
      g2 === 'unterkategorie' && this.group1() === 'gewaltform'
        ? new Set(this.categoryNames(active.members))
        : undefined;
    return this.clustersFor(g2, active.ids, parents);
  });

  /** Was gezeichnet wird; null = Werte laden noch (die alte Ansicht bleibt so lange stehen) */
  private readonly scene = computed<Scene | null>(() => {
    const g1 = this.group1();
    const l1 = this.level1Clusters();
    if (!l1) return null;
    const active = this.activeCluster();
    if (!active) {
      return {
        level: 1, dim: g1, clusters: l1, layout: g1 === 'gewaltform' ? 'category' : 'grid',
        base: null, colorDim: LOCAL_DIMS.has(g1) ? g1 : null,
      };
    }
    const base = this.clusterColors(g1, active);
    const g2 = this.group2();
    const l2 = this.level2Clusters();
    if (!l2) return null;
    if (g2 === 'keine') return { level: 2, dim: 'keine', clusters: l2, layout: 'fill', base, colorDim: null };
    return { level: 2, dim: g2, clusters: l2, layout: 'grid', base, colorDim: LOCAL_DIMS.has(g2) ? g2 : null };
  });

  /** Cluster, die gerade Labels haben (in der Reihenfolge der Anzeige) */
  protected readonly shownClusters = signal<Cluster[]>([]);
  /** Ebene der gezeichneten Ansicht */
  protected readonly shownLevel = signal<1 | 2>(1);

  /**
   * Seitenspalte auf Ebene 2 einer Gewaltform: Titel, Unterkategorien und Erklaerungstext aus dem Backend.
   * Nur ohne Untergruppierung oder nach Unterkategorie (die Pills gruppieren selbst nach Unterkategorie).
   */
  protected readonly info = computed(() => {
    const a = this.activeCluster();
    const g2 = this.group2();
    if (!a || this.group1() !== 'gewaltform' || a.members.length !== 1) return null;
    if (g2 !== 'keine' && g2 !== 'unterkategorie') return null;
    const name = CLOUD_CATEGORIES.find((c) => categoryKey(c.name) === a.members[0])?.name;
    if (!name) return null;
    const options = this.options();
    const subs = this.subcategoriesById();
    const group = options?.categories.find((c) => c.name === name);
    const subcategories = subcategoryValues(options, new Set([name]))
      // "Sonstige" hat keine Unterkategorien und steht dort selbst
      .filter((v) => v.label !== name)
      .map((v) => ({
        key: v.key,
        label: v.label,
        has: a.ids.some((id) => subs.get(id)?.includes(v.label)),
        description: group?.subcategories.find((c) => c.name === v.label)?.description ?? '',
      }));
    return { name, description: group?.description ?? '', subcategories };
  });

  /**
   * Text in der Karte: der Erklaerungstext der hervorgehobenen Unterkategorie, sonst der der Gewaltform.
   * key wechselt mit dem Text, damit er neu einblendet.
   */
  // ---------- Geschichten-Karte ----------

  /**
   * Schlagwoerter der geoeffneten Geschichte: ihre Gewaltformen, jeweils gefolgt von ihren Unterkategorien.
   * Kommen aus den Wolken-Daten, sind also sofort da (der Text wird erst nachgeladen).
   */
  protected readonly storyTags = computed(() => {
    const s = this.selected();
    if (!s) return [];
    const cats = this.categoriesById().get(s.id) ?? [s.category];
    const subs = this.subcategoriesById().get(s.id) ?? s.subcategories;
    return storyTagsFor(cats, subs, this.options());
  });

  /** Text der Geschichte, sobald er gezeigt werden darf (geladen und ggf. aufgedeckt) */
  private readonly storyText = computed(() => {
    const s = this.selected();
    if (!s) return null;
    return this.detail()?.text ?? (s.example ? s.text : null);
  });
  /** bisher sichtbarer Teil des Textes (Buchstabe fuer Buchstabe) */
  private readonly storyTyper = new Typewriter(() => this.reducedMotion || prefersReducedMotion());
  protected readonly storyTyped = this.storyTyper.typed;

  /** angezeigte Textebenen (waehrend der Ueberblendung zwei uebereinander) */
  protected readonly textLayers = signal<{ id: number; key: string; heading: string | null; text: string; leaving: boolean }[]>([]);
  private layerId = 0;
  private fadeTimer?: ReturnType<typeof setTimeout>;

  protected readonly infoText = computed(() => {
    const info = this.info();
    if (!info) return null;
    const key = this.highlighted()?.key;
    const sub = this.group2() === 'unterkategorie' ? info.subcategories.find((s) => s.key === key) : undefined;
    return sub
      ? { key: sub.key, heading: sub.label, text: sub.description }
      : { key: info.name, heading: null, text: info.description };
  });

  /** Geschichte mit Tastatur-Fokus (Pfeiltasten in der Wolke) */
  protected readonly keyStory = signal<number | null>(null);

  /** Die Gruppierung laedt gerade (die Auswahl ist schon umgestellt) */
  protected readonly groupLoading = computed(() => this.source() === 'live' && this.scene() === null);

  /** Hinweis bei Mehrfachwerten, wenn wirklich eine Geschichte in mehreren Clustern steht */
  protected readonly multiHint = computed(() => {
    const s = this.scene();
    if (!s || s.dim === 'keine' || !MULTI_VALUE.has(s.dim)) return false;
    const seen = new Set<number>();
    for (const c of s.clusters) {
      for (const id of c.ids) {
        if (seen.has(id)) return true;
        seen.add(id);
      }
    }
    return false;
  });

  /** hervorgehobenes Untercluster (nur sichtbare) */
  protected readonly highlighted = computed(() => {
    const key = this.highlight();
    return this.level2Clusters()?.find((c) => c.key === key) ?? null;
  });

  // ---------- Liste ----------

  protected readonly view = signal<View>('wolke');
  /** zuletzt berechnete Ansicht (bleibt stehen, waehrend eine neue Gruppierung laedt) */
  private readonly listScene = signal<Scene | null>(null);
  /** Farbe einer Gewaltform als Funktion (fuer die Liste) */
  protected readonly colorOf = (category: string) => this.color(category);

  /**
   * Abschnitte der Liste, genau die Gruppen der Wolke:
   * - Uebersicht: je Gruppe die neuesten Geschichten und "Alle ansehen"
   * - in einer Gruppe: alle (mit "Mehr laden"), bei Untergruppen je Untergruppe ein Abschnitt;
   *   eine hervorgehobene Untergruppe zeigt nur ihre Geschichten
   */
  protected readonly listSections = computed<ListSection[]>(() => {
    const scene = this.listScene();
    if (!scene) return [];
    const active = this.activeCluster();
    const prefix = `${scene.level}-${this.group1()}-${active?.key ?? ''}-${scene.dim}`;
    const total = scene.level === 1 ? this.allIds().length : (active?.ids.length ?? 0);
    const dim = scene.level === 1 ? this.group1() : scene.dim;
    const section = (c: Cluster, heading: boolean, limit: number): ListSection => ({
      key: `${prefix}-${c.key}`,
      cluster: c.key,
      heading: heading ? this.listHeading(c, dim, total) : null,
      color: heading && dim !== 'keine' ? this.singleColor(dim, c) : null,
      ids: c.ids,
      limit,
      openable: scene.level === 1,
    });
    if (scene.level === 1) return scene.clusters.map((c) => section(c, true, LIST_OVERVIEW));
    if (scene.dim === 'keine') return scene.clusters.map((c) => section(c, false, LIST_SINGLE));
    const hi = this.highlighted();
    if (hi) return [section(hi, true, LIST_SINGLE)];
    return scene.clusters.map((c) => section(c, true, LIST_SUBGROUP));
  });

  /** Ueberschrift eines Abschnitts: wie das Label in der Wolke (ausser Gewaltform mit Anteil) */
  private listHeading(c: Cluster, dim: Group2Key, total: number): string {
    if (dim === 'gewaltform' || dim === 'keine') return c.label;
    return `${c.label} · ${percent(c.ids.length, total)}`;
  }

  /** Farbe eines Clusters, wenn es genau zu einer Gewaltform gehoert */
  private singleColor(dim: DimKey, c: Cluster): string | null {
    const keys = this.clusterColors(dim, c);
    if (!keys || keys.size !== 1) return null;
    const cat = CLOUD_CATEGORIES.find((x) => keys.has(categoryKey(x.name)));
    return cat ? this.color(cat.name) : null;
  }

  /** Wechsel zwischen Wolke und Liste (Gruppierung und Auswahl bleiben) */
  protected setView(view: View): void {
    if (this.view() === view) return;
    this.selected.set(null);
    this.keyStory.set(null);
    this.view.set(view);
    this.writeUrl(false);
    this.announce(view === 'liste' ? 'Listenansicht.' : 'Wolkenansicht.');
    this.start();
  }

  /** "Alle ansehen" in der Liste: Gruppe oeffnen wie ein Klick in der Wolke */
  protected listOpen(key: string): void {
    const c = this.level1Clusters()?.find((x) => x.key === key);
    if (c) this.openCluster(c);
    this.scrollToList();
  }

  /** "Weiterlesen" in der Liste: die Geschichte als Karte oeffnen (wie ein Punkt in der Wolke) */
  protected listRead(id: number): void {
    const story = this.stories().find((s) => s.id === id);
    if (!story) return;
    // nach dem Schliessen zurueck auf "Weiterlesen"
    this.returnFocus = document.activeElement instanceof HTMLElement ? document.activeElement : null;
    this.open(story);
  }

  /** Schlagwort in der Liste: wie in der Karte der Wolke, danach nach oben zur Liste */
  protected listTag(tag: StoryTag): void {
    this.tagClicked(tag);
    this.scrollToList();
  }

  private scrollToList(): void {
    const el = this.host.nativeElement.querySelector('.stage-wrap') as HTMLElement | null;
    if (!el || typeof el.scrollIntoView !== 'function') return;
    if (el.getBoundingClientRect().top < 0) el.scrollIntoView({ block: 'start', behavior: 'smooth' });
  }

  /** Cluster je Gewaltform (fuer den Link im Popup) */
  private readonly categoryClusters = computed(() => this.clustersFor('gewaltform', this.allIds()) ?? []);

  private request?: Subscription;
  private dimRequests: Subscription[] = [];
  private viewReady = false;

  constructor() {
    this.readUrl();
    this.loadStories();
    this.loadOptions();

    // Werte fuer die gewaehlten Dimensionen nachladen
    effect(() => {
      const dims = [this.group1(), this.group2()];
      const ready = this.source() === 'live' && this.options() !== null;
      untracked(() => {
        if (ready) dims.forEach((d) => d !== 'keine' && this.loadDimension(d));
      });
    });
    // Text der Geschichte Buchstabe fuer Buchstabe zeigen
    effect(() => {
      const text = this.storyText();
      untracked(() => this.storyTyper.run(text));
    });
    // Karte bleibt beim Wechsel stehen: ihre Animationen neu starten (andere Gewaltform: Rahmen
    // waechst und Inhalt blendet ein; anderer Text: nur der Text blendet ein)
    let lastName: string | null = null;
    let lastText: string | null = null;
    effect(() => {
      const name = this.info()?.name ?? null;
      const text = this.infoText()?.key ?? null;
      untracked(() => {
        const nameChanged = lastName !== null && name !== null && name !== lastName;
        const textChanged = lastText !== null && text !== null && text !== lastText;
        lastName = name;
        lastText = text;
        if (nameChanged) this.replayAnimations('.info, .info-body');
        if (textChanged || nameChanged) this.crossfade();
        else if (text === null) this.textLayers.set([]);
        else if (!this.textLayers().length) this.crossfade();
      });
    });
    // neue Ansicht zeichnen, sobald sie berechnet ist
    effect(() => {
      const scene = this.scene();
      untracked(() => {
        if (!scene) return;
        this.listScene.set(scene);
        this.applyScene(scene);
      });
    });
  }

  private dots: Dot[] = [];
  private leaving: LeavingDot[] = [];
  private dust: Dust[] = [];
  private states: ClusterState[] = [];
  private lastScene: Scene | null = null;
  private orbit = { yaw: 0, pitch: BASE_TILT, vYaw: AUTO_ROTATION, vPitch: 0 };
  private drag = { active: false, id: -1, startX: 0, startY: 0, lastX: 0, lastY: 0, moved: false };
  private hover = -1;
  /** Punkt unter dem Zeiger (nur auf Ebene 2, dort oeffnet ein Klick die Geschichte) */
  private hoverDot = -1;
  /** Hervorhebung einer Geschichte 0..1 (weiches Ein- und Ausblenden) und ihre id */
  private focusFade = 0;
  private lastFocus: number | null = null;
  /** per Tastatur geoeffnete Geschichte: nach dem Schliessen dorthin zurueck */
  private returnStory: number | null = null;
  /** aus der Liste geoeffnet: nach dem Schliessen Fokus zurueck auf diesen Knopf */
  private returnFocus: HTMLElement | null = null;
  private width = 0;
  private height = 0;
  private frame = 0;
  private visible = false;
  private flyIn = 0;
  /** aktueller Platz fuer die Seitenspalte (px, weich animiert) */
  private infoShift = 0;
  private reducedMotion = false;
  private resizeObserver?: ResizeObserver;
  private intersectionObserver?: IntersectionObserver;
  private readonly unsubscribers: (() => void)[] = [];

  ngAfterViewInit(): void {
    if (typeof window === 'undefined') return;
    // Browser-Zurueck/Vor: Zustand aus der URL uebernehmen (auch ohne Zeichenflaeche)
    const popstate = () => this.zone.run(() => this.readUrl());
    window.addEventListener('popstate', popstate);
    this.unsubscribers.push(() => window.removeEventListener('popstate', popstate));
    if (typeof ResizeObserver === 'undefined') return;
    const motion = window.matchMedia('(prefers-reduced-motion: reduce)');
    this.reducedMotion = motion.matches;
    this.flyIn = this.reducedMotion ? 1 : 0;
    this.viewReady = true;
    const scene = this.scene();
    if (scene) this.applyScene(scene);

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
        // Touch: nur Tippen, Wischen bleibt frei zum Scrollen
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
        // Punkt unter dem Zeiger (beide Ebenen): seine Geschichte leuchtet in allen Gruppen auf
        this.hoverDot = this.findDot(x, y);
        this.hover = this.findCluster(x, y);
        canvas.style.cursor = this.hoverDot >= 0 || this.hover >= 0 ? 'pointer' : 'grab';
        if (this.reducedMotion) this.start();
      };
      const release = (e: PointerEvent) => {
        if (!this.drag.active || e.pointerId !== this.drag.id) return;
        const wasClick = !this.drag.moved;
        this.drag.active = false;
        canvas.style.cursor = 'grab';
        if (wasClick) {
          const { x, y } = position(e);
          // Ebene 2: ein einzelner Punkt oeffnet die Geschichte
          const dot = this.shownLevel() === 2 ? this.findDot(x, y) : -1;
          if (dot >= 0) {
            const story = this.storyOf(this.dots[dot]);
            if (story) this.zone.run(() => this.open(story));
            return;
          }
          const hit = this.findCluster(x, y);
          if (hit >= 0) {
            const key = this.states[hit].cluster.key;
            this.zone.run(() => this.clusterClicked(key));
          }
        }
      };
      const leave = () => {
        if (this.drag.active) return;
        this.hover = this.hoverDot = -1;
        if (this.reducedMotion) this.start();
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
    this.storyTyper.stop();
    clearTimeout(this.fadeTimer);
    this.request?.unsubscribe();
    this.dimRequests.forEach((r) => r.unsubscribe());
    cancelAnimationFrame(this.frame);
    this.resizeObserver?.disconnect();
    this.intersectionObserver?.disconnect();
    this.unsubscribers.forEach((f) => f());
  }

  // ---------- Daten ----------

  /**
   * Laedt nur id, Gewaltformen und Datum aller Geschichten (eine kleine Anfrage).
   * Der Text kommt erst beim Klick auf einen Punkt (open). Bei einem Fehler: Beispiele.
   */
  private loadStories(): void {
    this.request = this.api.cloud().subscribe({
      next: (points) => this.setStories(storiesFromApi(points), 'live'),
      error: () => {
        // Beispiele sind nicht gruppierbar: zurueck zur Gruppierung nach Gewaltform
        this.group1.set('gewaltform');
        this.group2.set('keine');
        this.highlight.set(null);
        this.setStories(generateStories(), 'examples');
      },
    });
  }

  /** Namen und IDs der Gruppen (nie fest im Code); ohne Antwort gibt es nur die Gewaltformen */
  private loadOptions(): void {
    this.api.options().subscribe({
      next: (o) => this.options.set(o),
      error: () => {},
    });
  }

  /**
   * Werte einer Dimension pro Geschichte. Die API liefert sie nicht direkt; deshalb eine gefilterte
   * Anfrage je Auspraegung (z. B. alle Geschichten mit Alter 14-17) und Zusammenfuehren ueber die IDs.
   */
  private loadDimension(dim: DimKey): void {
    const options = this.options();
    if (LOCAL_DIMS.has(dim) || !options || this.dimData()[dim] || this.dimLoading.has(dim)) return;
    const requests: Observable<{ key: string; points: CloudPoint[] }>[] = [];
    const ask = (key: string, filters: CloudFilters) =>
      requests.push(this.api.cloud(filters).pipe(map((points) => ({ key, points }))));
    if (dim === 'zeitraum') {
      ask(ONGOING_VALUE.key, { ongoing: true });
      valuesFromOptions(options.time_since).forEach((v) => ask(v.key, { time_since_id: [v.id] }));
    } else {
      const param = DIM_PARAM[dim]!;
      const lists: Partial<Record<DimKey, { id: number; name: string }[]>> = {
        alter: options.age_groups,
        geschlecht: options.genders,
        plattform: options.platforms,
        beziehung: options.perpetrator_relations,
      };
      valuesFromOptions(lists[dim] ?? []).forEach((v) => ask(v.key, { [param]: [v.id] }));
    }
    this.dimLoading.add(dim);
    this.dimRequests.push(
      forkJoin(requests).subscribe({
        next: (results) => {
          this.dimLoading.delete(dim);
          const values = new Map<number, string[]>();
          for (const { key, points } of results) {
            for (const p of points) {
              if (!values.has(p.id)) values.set(p.id, []);
              values.get(p.id)!.push(key);
            }
          }
          this.dimData.update((d) => ({ ...d, [dim]: values }));
        },
        error: () => {
          this.dimLoading.delete(dim);
          this.dimFailed.set(true);
          // zurueck zur Gruppierung, die ohne weitere Anfragen geht
          if (this.group1() === dim) this.setGroup1('gewaltform');
          if (this.group2() === dim) this.setGroup2('keine');
        },
      }),
    );
  }

  /** Cluster einer Dimension fuer diese Geschichten; null, solange die Werte laden */
  private clustersFor(dim: DimKey, ids: number[], parents?: ReadonlySet<string>): Cluster[] | null {
    const cats = this.categoriesById();
    if (dim === 'gewaltform') {
      return buildClusters(ids, (id) => (cats.get(id) ?? []).map(categoryKey), dimensionValues(dim, null));
    }
    if (dim === 'unterkategorie') {
      // steckt schon in den Punkten; "Sonstige" hat keine Unterkategorien und steht selbst in der Liste
      const values = subcategoryValues(this.options(), parents);
      const keyOf = new Map(values.map((v) => [v.label, v.key]));
      const subs = this.subcategoriesById();
      return buildClusters(
        ids,
        (id) => [...(subs.get(id) ?? []), ...(cats.get(id) ?? [])].map((n) => keyOf.get(n)).filter((k): k is string => !!k),
        values,
      );
    }
    const values = this.dimData()[dim];
    if (!values) return null;
    return buildClusters(ids, (id) => values.get(id) ?? [], dimensionValues(dim, this.options()));
  }

  private setStories(stories: Story[], source: Source): void {
    this.stories.set(stories);
    this.source.set(source);
  }

  /** "Filter zuruecksetzen": zurueck zur Startansicht (Gewaltform, keine Auswahl) */
  protected reset(): void {
    if (!this.changed()) return;
    this.group1.set('gewaltform');
    this.selection.set(null);
    this.group2.set('keine');
    this.highlight.set(null);
    this.writeUrl(false);
    this.announce('Startansicht: alle Geschichten nach Gewaltform.');
  }

  // ---------- Ebenen und Gruppierung ----------

  protected dimLabel(dim: Group2Key): string {
    return DIMENSIONS.find((d) => d.key === dim)?.label ?? 'keine';
  }

  /**
   * Text im Label: nur der Name; ausserhalb der Gewaltform-Gruppierung mit Anteil, z. B. "14-17 · 12 %".
   * Der Anteil bezieht sich auf alle Geschichten der Ebene (Ebene 2: das geoeffnete Cluster).
   * Bei Mehrfachwerten (Plattform) kann die Summe ueber 100 % liegen.
   */
  protected clusterText(c: Cluster): string {
    const scene = this.lastScene;
    if (!scene || scene.dim === 'keine' || scene.dim === 'gewaltform') return c.label;
    return `${c.label} · ${percent(c.ids.length, this.levelTotal())}`;
  }

  /** Anteil des geoeffneten Clusters fuer den Breadcrumb (nur ausserhalb der Gewaltform-Gruppierung) */
  protected crumbText(c: Cluster): string {
    if (this.group1() === 'gewaltform') return c.label;
    return `${c.label} · ${percent(c.ids.length, this.allIds().length)}`;
  }

  /** Anzahl Geschichten, auf die sich die Prozente der gezeigten Ebene beziehen */
  private levelTotal(): number {
    return this.activeCluster()?.ids.length ?? this.allIds().length;
  }

  /** Farbpunkt im Label, wenn das Cluster genau eine Gewaltform ist */
  protected labelColor(c: Cluster): string | null {
    const scene = this.lastScene;
    if (!scene) return null;
    // Ebene 2 ohne Untergruppen: das Cluster ist das von Ebene 1
    const dim = scene.layout === 'fill' ? this.group1() : scene.colorDim;
    return dim ? this.singleColor(dim, c) : null;
  }

  /**
   * Gewaltformen (Kuerzel), deren Farben in einem Cluster vorkommen duerfen:
   * Gewaltform-Cluster nur die eigene, Unterkategorie-Cluster nur die ihrer Oberkategorie.
   */
  private clusterColors(dim: DimKey, c: Cluster): Set<string> | null {
    if (dim === 'gewaltform') return new Set(c.members);
    if (dim === 'unterkategorie') {
      const parents = this.subParent();
      return new Set(c.members.map((m) => parents.get(m)).filter((p): p is string => !!p).map(categoryKey));
    }
    return null;
  }

  /** Namen der Gewaltformen zu ihren Kuerzeln */
  private categoryNames(keys: string[]): string[] {
    return CLOUD_CATEGORIES.filter((c) => keys.includes(categoryKey(c.name))).map((c) => c.name);
  }

  /** Auswahl "Gruppieren nach" (Ebene 1 oder 2) */
  protected setGroup(key: Group2Key): void {
    if (this.activeCluster()) this.setGroup2(key);
    else if (key !== 'keine') this.setGroup1(key);
  }

  protected currentGroup(): Group2Key {
    return this.activeCluster() ? this.group2() : this.group1();
  }

  private setGroup1(dim: DimKey): void {
    if (this.group1() === dim && !this.selection()) return;
    this.group1.set(dim);
    this.selection.set(null);
    this.group2.set('keine');
    this.highlight.set(null);
    this.writeUrl(false);
    this.announce(`Gruppiert nach ${this.dimLabel(dim)}.`);
  }

  private setGroup2(dim: Group2Key): void {
    if (this.group2() === dim || dim === this.group1()) return;
    this.group2.set(dim);
    this.highlight.set(null);
    this.writeUrl(false);
    this.announce(dim === 'keine' ? 'Ohne Untergruppen.' : `Innerhalb gruppiert nach ${this.dimLabel(dim)}.`);
  }

  /** Klick auf ein Cluster (Label oder Punktflaeche) */
  protected clusterClicked(key: string): void {
    const c = this.shownClusters().find((x) => x.key === key);
    if (!c) return;
    if (this.shownLevel() === 1) this.openCluster(c);
    else this.toggleHighlight(c);
  }

  /** Ebene 2 fuer ein Cluster oeffnen (neuer Eintrag im Verlauf, damit Zurueck funktioniert) */
  private openCluster(c: Cluster, keep = false): void {
    // schon auf Ebene 2 (z. B. Wechsel ueber die Legende): Eintrag ersetzen, damit Zurueck zur Uebersicht fuehrt
    const push = !this.selection();
    this.selection.set(c.key);
    if (!keep) {
      this.group2.set('keine');
      this.highlight.set(null);
    }
    this.writeUrl(push);
    this.announce(`${this.dimLabel(this.group1())}: ${this.crumbText(c)}.`);
    setTimeout(() => this.crumbBackRef?.nativeElement.focus());
  }

  private toggleHighlight(c: Cluster): void {
    const on = this.highlight() !== c.key;
    this.highlight.set(on ? c.key : null);
    this.announce(on ? `${this.clusterText(c)} hervorgehoben.` : 'Hervorhebung aufgehoben.');
  }

  /** Zurueck zu Ebene 1 mit der dort gewaehlten Gruppierung */
  protected backToOverview(): void {
    const key = this.selection();
    if (typeof history !== 'undefined' && history.state?.cloudLevel2) {
      // per Klick hereingekommen: Verlauf zurueck (popstate setzt den Zustand)
      history.back();
    } else {
      this.selection.set(null);
      this.group2.set('keine');
      this.highlight.set(null);
      this.writeUrl(false);
    }
    this.announce('Alle Geschichten.');
    // Fokus auf das Label des eben verlassenen Clusters
    setTimeout(() => this.focusLabel(key), 60);
  }

  private focusLabel(key: string | null): void {
    const el = this.host.nativeElement.querySelector(`.label[data-key="${key}"]`) as HTMLElement | null;
    el?.focus();
  }

  private announce(text: string): void {
    this.announcement.set(text);
  }

  // ---------- URL ----------

  /** Zustand aus der URL lesen (beim Start und bei Zurueck/Vor) */
  private readUrl(): void {
    if (typeof window === 'undefined') return;
    const p = new URLSearchParams(window.location.search);
    const g1 = DIMENSIONS.find((d) => d.key === p.get('gruppe'))?.key ?? 'gewaltform';
    const g2raw = p.get('gruppe2');
    const g2: Group2Key = DIMENSIONS.find((d) => d.key === g2raw && d.key !== g1)?.key ?? 'keine';
    this.group1.set(g1);
    this.selection.set(p.get('auswahl'));
    this.group2.set(g2);
    this.highlight.set(null);
    this.view.set(p.get('ansicht') === 'liste' ? 'liste' : 'wolke');
  }

  /** Zustand in die URL schreiben; push = neuer Eintrag im Verlauf (nur beim Oeffnen von Ebene 2) */
  private writeUrl(push: boolean): void {
    if (typeof window === 'undefined') return;
    const p = new URLSearchParams();
    if (this.group1() !== 'gewaltform') p.set('gruppe', this.group1());
    if (this.selection()) p.set('auswahl', this.selection()!);
    if (this.selection() && this.group2() !== 'keine') p.set('gruppe2', this.group2());
    if (this.view() === 'liste') p.set('ansicht', 'liste');

    const query = p.toString();
    const url = window.location.pathname + (query ? `?${query}` : '') + window.location.hash;
    if (url === window.location.pathname + window.location.search + window.location.hash) return;
    if (push) {
      history.pushState({ cloudLevel2: true }, '', url);
    } else {
      // Markierung behalten, damit "Zurueck" auf Ebene 2 weiter den Verlauf nutzt
      history.replaceState(history.state, '', url);
    }
  }

  // ---------- Popup ----------

  protected open(s: Story): void {
    this.selected.set(s);
    this.detail.set(null);
    this.detailFailed.set(false);
    // ganze Geschichte erst jetzt laden (die Wolke kennt nur id und Gewaltformen)
    if (!s.example) {
      this.api.story(s.id).subscribe({
        next: (d) => {
          if (this.selected()?.id === d.id) this.detail.set(d);
        },
        error: () => this.detailFailed.set(true),
      });
    }
    this.start();
    // Fokus ins Popup setzen, damit Tastatur und Screenreader folgen
    setTimeout(() => this.popupCloseRef?.nativeElement.focus());
  }

  protected close(): void {
    this.selected.set(null);
    const focus = this.returnFocus;
    this.returnFocus = null;
    if (focus?.isConnected) setTimeout(() => focus.focus());
    // per Tastatur geoeffnet: Fokus zurueck in die Wolke, auf dieselbe Geschichte
    const back = this.returnStory;
    this.returnStory = null;
    if (back !== null) {
      setTimeout(() => {
        this.canvasRef.nativeElement.focus();
        this.keyStory.set(back);
        this.start();
      });
    }
    this.start();
  }

  /** Link im Popup: Ebene 2 dieser Gewaltform, falls sie gross genug ist */
  protected canShowCategory(category: string): boolean {
    const key = categoryKey(category);
    if (this.group1() === 'gewaltform' && this.selection() === key) return false;
    return this.categoryClusters().some((c) => c.key === key);
  }

  /**
   * Gewaltform oeffnen (Link im Popup, Legende).
   * keep (Legende): die aktuelle Gruppierung mitnehmen, nur fuer die gewaehlte Gewaltform:
   * - auf Ebene 2: Untergruppierung und Hervorhebung bleiben (eine hervorgehobene Gruppe, die es
   *   in der neuen Gewaltform nicht gibt, ist einfach nicht hervorgehoben)
   * - auf Ebene 1, z. B. nach Zeitraum: die Gewaltform wird darin nach Zeitraum gruppiert
   * Nach Gewaltform gruppieren geht innerhalb einer Gewaltform nicht: dann "keine".
   */
  protected showCategory(category: string, keep = false): void {
    const c = this.categoryClusters().find((x) => x.key === categoryKey(category));
    if (!c) return;
    const inner: Group2Key = !keep ? 'keine' : this.selection() ? this.group2() : this.group1();
    const keepHighlight = keep && !!this.selection();
    this.selected.set(null);
    this.group1.set('gewaltform');
    this.openCluster(c, keepHighlight);
    this.group2.set(inner === 'gewaltform' ? 'keine' : inner);
    this.writeUrl(false);
  }

  /** true = diese Gewaltform ist gerade geoeffnet (Ebene 2) */
  protected legendOpen(category: string): boolean {
    return this.group1() === 'gewaltform' && this.selection() === categoryKey(category);
  }

  /** Legenden-Eintrag klickbar, wenn es Geschichten dazu gibt oder er gerade offen ist */
  protected legendClickable(category: string): boolean {
    return this.legendOpen(category) || this.canShowCategory(category);
  }

  /** Klick in der Legende: Gewaltform oeffnen, bei der offenen zurueck zur Uebersicht */
  protected legendClicked(category: string): void {
    if (this.legendOpen(category)) this.backToOverview();
    else this.showCategory(category, true);
  }

  protected onEscape(): void {
    if (this.selected()) {
      this.close();
    } else if (this.keyStory() !== null) {
      this.keyStory.set(null);
      this.start();
    } else if (this.highlight()) {
      const c = this.highlighted();
      if (c) this.toggleHighlight(c);
      else this.highlight.set(null);
    } else if (this.activeCluster()) {
      this.backToOverview();
    }
  }

  // ---------- Seitenspalte einer Gewaltform ----------

  /**
   * Klick auf eine Unterkategorie in der Karte: innerhalb nach Unterkategorie gruppieren, sie hervorheben
   * und ihren Erklaerungstext zeigen; ein zweiter Klick fuehrt zurueck zur ganzen Gewaltform.
   */
  protected subClicked(key: string, label: string): void {
    if (this.group2() === 'unterkategorie' && this.highlight() === key) {
      this.setGroup2('keine');
      this.announce(`Alle Geschichten zu ${this.info()?.name ?? ''}.`);
      return;
    }
    if (this.group2() !== 'unterkategorie') this.setGroup2('unterkategorie');
    this.highlight.set(key);
    this.announce(`${label} hervorgehoben.`);
  }

  /**
   * Neuen Text einblenden und den bisherigen gleichzeitig ausblenden (Ueberblendung).
   * Der ausblendende bleibt kurz stehen und wird danach entfernt.
   */
  private crossfade(): void {
    const t = this.infoText();
    if (!t) {
      this.textLayers.set([]);
      return;
    }
    const old = this.textLayers().filter((l) => !l.leaving).map((l) => ({ ...l, leaving: true }));
    this.textLayers.set([...old, { ...t, id: ++this.layerId, leaving: false }]);
    clearTimeout(this.fadeTimer);
    this.fadeTimer = setTimeout(() => this.textLayers.update((ls) => ls.filter((l) => !l.leaving)), TEXT_FADE_MS);
  }

  /** CSS-Animationen der Karte nach dem naechsten Rendern neu abspielen */
  private replayAnimations(selector: string): void {
    setTimeout(() => {
      const card = this.infoCardRef?.nativeElement;
      if (!card || typeof card.getAnimations !== 'function') return;
      const targets = [card, ...Array.from(card.querySelectorAll<HTMLElement>('*'))].filter((el) => el.matches(selector));
      for (const el of targets) {
        for (const a of el.getAnimations()) {
          a.cancel();
          a.play();
        }
      }
    });
  }

  // ---------- Hervorhebung einer Geschichte und Tastatur ----------

  /** Geschichte, die gerade hervorgehoben ist: Punkt unter dem Zeiger, sonst Tastatur-Fokus */
  private focusId(): number | null {
    if (this.hoverDot >= 0) return this.dots[this.hoverDot]?.id ?? null;
    return this.keyStory();
  }

  /**
   * Pfeiltasten in der Wolke: von Geschichte zu Geschichte (in der Reihenfolge der Gruppen),
   * Enter oder Leertaste oeffnet sie, Pos1/Ende springen an den Anfang/das Ende.
   */
  protected onCloudKey(e: KeyboardEvent): void {
    const clusters = this.shownClusters();
    const order = storyOrder(clusters);
    if (!order.length) return;
    const current = this.keyStory();
    const i = current === null ? -1 : order.indexOf(current);
    let next: number;
    switch (e.key) {
      case 'ArrowRight':
      case 'ArrowDown':
        next = order[(i + 1) % order.length];
        break;
      case 'ArrowLeft':
      case 'ArrowUp':
        next = order[i <= 0 ? order.length - 1 : i - 1];
        break;
      case 'Home':
        next = order[0];
        break;
      case 'End':
        next = order[order.length - 1];
        break;
      case 'Enter':
      case ' ': {
        if (current === null) return;
        e.preventDefault();
        const dot = this.dots.find((d) => d.id === current);
        const story = (dot && this.storyOf(dot)) ?? this.stories().find((s) => s.id === current);
        if (story) {
          this.returnStory = current;
          this.open(story);
        }
        return;
      }
      default:
        return;
    }
    e.preventDefault();
    this.keyStory.set(next);
    this.announce(
      `Geschichte ${order.indexOf(next) + 1} von ${order.length}, liegt in: ${groupsOf(next, clusters).join(', ')}. Enter öffnet sie.`,
    );
    this.start();
  }

  /** Fokus verlaesst die Wolke: Hervorhebung aufheben (ausser ein Popup wurde per Tastatur geoeffnet) */
  protected onCloudBlur(): void {
    if (this.returnStory !== null) return;
    this.keyStory.set(null);
    this.start();
  }

  /** CSS-Farbe einer Gewaltform */
  protected color(category: string): string {
    return categoryColor(category, this.light());
  }

  /** Legende: aktive Gewaltform hervorheben (Ebene 2 einer Gewaltform-Gruppierung) */
  protected legendState(category: string): 'active' | 'dimmed' | null {
    const active = this.activeCluster();
    const keys = active ? this.clusterColors(this.group1(), active) : null;
    if (!keys) return null;
    return keys.has(categoryKey(category)) ? 'active' : 'dimmed';
  }

  /** Datum deutsch anzeigen (fuer das Template) */
  protected readonly formatDate = formatDate;

  /** Klick in den Text: sofort ganz zeigen */
  protected finishTyping(): void {
    this.storyTyper.finish();
  }

  /** Datum oben in der Karte (Beispiele haben keins) */
  protected storyDate(s: Story): string {
    if (s.example) return 'Erfundenes Beispiel';
    const d = this.detail();
    return d && d.id === s.id ? formatDate(d.created_on) : s.context.replace(/^geteilt am /, '');
  }

  /** Schlagwort angeklickt: die Gewaltform oeffnen, bei einer Unterkategorie diese darin hervorheben */
  protected tagClicked(tag: StoryTag): void {
    if (this.legendOpen(tag.category)) this.close();
    else this.showCategory(tag.category);
    if (tag.kind === 'sub' && !(this.group2() === 'unterkategorie' && this.highlight() === tag.key)) {
      this.subClicked(tag.key, tag.label);
    }
  }

  protected readonly facts = storyFacts;

  // ---------- Wolken ----------

  /**
   * Baut Punkte, Staub und Cluster fuer eine neue Ansicht.
   * Punkte derselben Geschichte und Gewaltform starten an ihrer alten Stelle und wandern zur neuen;
   * neue Punkte blenden ein, wegfallende blenden aus.
   */
  private applyScene(scene: Scene): void {
    this.lastScene = scene;
    this.shownClusters.set(scene.clusters);
    this.shownLevel.set(scene.level);
    // alte Punkte gelten nicht mehr; Tastatur-Fokus nur behalten, wenn die Geschichte noch da ist
    this.hoverDot = -1;
    const key = this.keyStory();
    if (key !== null && !scene.clusters.some((c) => c.ids.includes(key))) this.keyStory.set(null);
    if (!this.viewReady) return;

    const first = this.dots.length === 0 && this.dust.length === 0 && this.flyIn < 1;
    const gauss = () => {
      const u = 1 - Math.random();
      return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * Math.random());
    };
    const flyInX = () => (first && !this.reducedMotion ? (Math.random() - 0.5) * 1400 : 0);
    const flyInY = () => (first && !this.reducedMotion ? (Math.random() - 0.5) * 700 : 0);

    // alte Positionen je Geschichte und Gewaltform merken
    const old = new Map<string, { x: number; y: number }[]>();
    for (const d of this.dots) {
      if (d.sx < -900 || d.alpha < 0.3) continue;
      const k = `${d.id}|${d.category}`;
      if (!old.has(k)) old.set(k, []);
      old.get(k)!.push({ x: d.sx, y: d.sy });
    }

    // Positionen der Cluster
    const grid = scene.layout === 'grid' ? gridPositions(scene.clusters.length, this.info() !== null) : null;
    const cats = this.categoriesById();
    const colorsOf = (c: Cluster, id: number) => {
      const allowed = scene.colorDim ? this.clusterColors(scene.colorDim, c) : null;
      return (cats.get(id) ?? []).filter((cat) => {
        const k = categoryKey(cat);
        return (!scene.base || scene.base.has(k)) && (!allowed || allowed.has(k));
      });
    };
    const pointsOf = scene.clusters.map((c) =>
      c.ids.flatMap((id) => colorsOf(c, id).map((category) => ({ id, category }))),
    );
    const baseR = (n: number) => 34 + Math.sqrt(n) * 11;
    const maxBase = Math.max(...pointsOf.map((p) => baseR(p.length)), 1);
    const fit = grid ? Math.min(1, (grid.cellW * 0.42) / maxBase, (grid.cellH * 0.48) / maxBase) : 1;

    const previous = new Map(this.states.map((s) => [s.cluster.key, s]));
    this.states = scene.clusters.map((c, i) => {
      let pos: Point3 = { x: 0, y: 0, z: 0 };
      if (scene.layout === 'category') {
        pos = categoryPosition(c.members[0]) ?? { x: 0, y: 0, z: 0 };
      } else if (grid) {
        pos = grid.points[i];
      }
      const prev = previous.get(c.key);
      return {
        cluster: c,
        pos,
        baseR: baseR(pointsOf[i].length) * fit,
        fill: scene.layout === 'fill',
        cx: prev?.cx ?? 0,
        cy: prev?.cy ?? 0,
        r: prev?.r ?? 0,
        // die Startansicht ist sofort da; spaeter blenden neue Cluster ein
        appear: first || this.reducedMotion ? 1 : prev ? prev.appear : 0,
        dim: 0,
      };
    });

    // wegfallende Punkte ausblenden
    const leaving: LeavingDot[] = [];
    const used = new Map<string, number>();

    const dots: Dot[] = [];
    this.dust = [];
    this.states.forEach((state, ci) => {
      const points = pointsOf[ci];
      // Bereiche je Gewaltform, damit gleiche Farben beieinander liegen
      const shares = CLOUD_CATEGORIES.map((cat) => ({
        category: cat.name,
        n: points.filter((p) => p.category === cat.name).length,
      })).filter((s) => s.n > 0);
      const single = shares.length <= 1;
      // einfarbig: wie bisher 2 bis 4 lose Haufen
      const lumps = Array.from({ length: 2 + Math.floor(Math.random() * 3) }, () => ({
        x: gauss() * 0.25, y: gauss() * 0.25, z: gauss() * 0.25, spread: 0.28 + Math.random() * 0.15,
      }));
      const blobs = single ? null : colorBlobs(shares);
      const place = (category: string, wide: number): Point3 => {
        const b: ColorBlob | undefined = blobs?.get(category);
        if (b) {
          return { x: b.x + gauss() * b.spread * wide, y: b.y + gauss() * b.spread * wide, z: b.z + gauss() * b.spread * wide };
        }
        const l = lumps[Math.floor(Math.random() * lumps.length)];
        const s = l.spread * wide;
        return { x: l.x + gauss() * s, y: l.y + gauss() * s, z: l.z + gauss() * s };
      };

      // Staub
      const dustCount = DUST_BASE + points.length * DUST_PER_STORY;
      const total = points.length;
      for (let i = 0; i < dustCount; i++) {
        let category = 'Sonstige';
        if (total) category = points[Math.floor(Math.random() * total)].category;
        const u = place(category, Math.random() < 0.15 ? 2.2 : 1.15);
        this.dust.push({
          state, category, ux: u.x, uy: u.y, uz: u.z, ox: flyInX(), oy: flyInY(), vx: 0, vy: 0,
          alpha: first || this.reducedMotion ? 1 : 0, seed: Math.random() * Math.PI * 2,
        });
      }

      // Punkte
      for (const p of points) {
        const k = `${p.id}|${p.category}`;
        const pool = old.get(k);
        const n = used.get(k) ?? 0;
        // gleiche Geschichte: von der alten Stelle loswandern (auch wenn sie jetzt oefter vorkommt)
        const from = pool?.length ? pool[Math.min(n, pool.length - 1)] : null;
        used.set(k, n + 1);
        const u = place(p.category, Math.random() < 0.08 ? 1.8 : 1);
        dots.push({
          id: p.id, category: p.category, state, ux: u.x, uy: u.y, uz: u.z,
          ox: flyInX(), oy: flyInY(), vx: 0, vy: 0,
          from: this.reducedMotion ? null : from,
          sx: -999, sy: -999, size: 0,
          alpha: first || from || this.reducedMotion ? 1 : 0,
          seed: Math.random() * Math.PI * 2,
          glows: Math.random() < GLOW_SHARE * 2,
        });
      }
    });

    // alte Punkte, die keinen Nachfolger haben, blenden aus
    for (const [k, pool] of old) {
      const n = used.get(k) ?? 0;
      const cat = k.slice(k.indexOf('|') + 1);
      pool.slice(n).forEach((pos) => leaving.push({ x: pos.x, y: pos.y, size: 2.5, category: cat, alpha: 1 }));
    }
    this.leaving = this.reducedMotion ? [] : leaving;
    this.dots = dots;
    this.start();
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

  /** Punkt unter dem Zeiger (nur gut sichtbare) */
  private findDot(x: number, y: number): number {
    let best = -1;
    let bestDistance = Infinity;
    this.dots.forEach((p, i) => {
      if (p.alpha < 0.5 || p.state.dim > 0.5) return;
      const distance = Math.hypot(p.sx - x, p.sy - y);
      if (distance < p.size + 6 && distance < bestDistance) {
        best = i;
        bestDistance = distance;
      }
    });
    return best;
  }

  /** Geschichte zu einem Punkt (Eintrag mit der Farbe dieses Punkts) */
  private storyOf(d: Dot): Story | undefined {
    const all = this.stories();
    return all.find((s) => s.id === d.id && s.category === d.category) ?? all.find((s) => s.id === d.id);
  }

  /** Cluster unter dem Zeiger (nur anklickbare) */
  private findCluster(x: number, y: number): number {
    let best = -1;
    let bestScore = Infinity;
    this.states.forEach((s, i) => {
      if (s.appear < 0.5) return;
      const d = Math.hypot(s.cx - x, s.cy - y);
      const score = d / Math.max(s.r, 1);
      if (d < s.r * 1.05 + 12 && score < bestScore) {
        best = i;
        bestScore = score;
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

  /** Zeichnet ein Bild; gibt zurueck, ob Uebergaenge noch laufen (fuer reduzierte Bewegung) */
  private draw(now: number, dt: number): boolean {
    const ctx = this.canvasRef.nativeElement.getContext('2d');
    if (!ctx || !this.width) return false;
    ctx.clearRect(0, 0, this.width, this.height);

    const t = this.reducedMotion ? 0 : now / 1000;
    this.flyIn = Math.min(1, this.flyIn + dt / 120);
    const spring = this.flyIn < 1 ? (1 - Math.pow(1 - this.flyIn, 3)) * FLY_IN_SPRING : REGROUP_SPRING;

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

    // Massstab: das Desktop-Layout ist fuer 1240 px Breite entworfen
    // Karte links (nur breit genug): Wolke weich nach rechts ruecken
    const panelTarget = this.info() && this.width > INFO_BREAKPOINT ? INFO_WIDTH : 0;
    this.infoShift += (panelTarget - this.infoShift) * (this.reducedMotion ? 1 : 1 - Math.pow(0.88, dt));
    const shifting = Math.abs(panelTarget - this.infoShift) > 0.5;
    if (!shifting) this.infoShift = panelTarget;
    const usable = this.width - this.infoShift;
    const scaleX = Math.min(1, usable / 1240);
    const scale = Math.max(0.55, scaleX);
    const mx = this.infoShift + usable / 2;
    const my = this.height / 2;

    let animating = shifting;
    const speed = this.reducedMotion ? 1 : 1 - Math.pow(0.9, dt);
    const fade = this.reducedMotion ? 1 : 1 - Math.pow(0.88, dt);
    // nur eine Gruppe, die es hier gibt (nach einem Wechsel der Gewaltform evtl. keine)
    const highlight = this.highlighted()?.key ?? null;
    const positions = this.states.map((w) => {
      const targetDim = highlight && w.cluster.key !== highlight ? 1 : 0;
      w.appear += (1 - w.appear) * speed;
      w.dim += (targetDim - w.dim) * speed;
      if (1 - w.appear > 0.01 || Math.abs(targetDim - w.dim) > 0.01) animating = true;

      const r = w.fill ? Math.min(this.height * 0.36, 230, usable * 0.4) : w.baseR * scale;
      const ox = w.pos.x * scaleX * 0.95;
      const oy = w.pos.y * scale;
      const oz = w.pos.z * scale;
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
    const stateIndex = new Map(this.states.map((s, i) => [s, i]));

    const light = this.light();
    const rgb = new Map(CLOUD_CATEGORIES.map((c) => [c.name, categoryRgb(c.name, light)]));
    const colorOf = (cat: string) => rgb.get(cat) ?? categoryRgb('Sonstige', light);
    const drift = this.reducedMotion ? 0 : 1.4;
    const dimFactor = (w: ClusterState) => w.appear * (1 - w.dim * 0.78);

    // eine Geschichte im Fokus (Zeiger oder Tastatur): ihre Punkte leuchten, alle anderen leicht abgedunkelt
    const fid = this.focusId();
    if (fid !== null) this.lastFocus = fid;
    const focusTarget = fid !== null ? 1 : 0;
    this.focusFade += (focusTarget - this.focusFade) * speed;
    if (Math.abs(focusTarget - this.focusFade) > 0.01) animating = true;
    else this.focusFade = focusTarget;
    const fFocus = this.focusFade;
    const focusOn = fFocus > 0 ? this.lastFocus : null;
    const otherDim = 1 - 0.55 * fFocus;
    // Linien neutral, damit die Farben der Gewaltformen bestimmen
    const ink = light ? '0,0,0' : '255,255,255';

    // ausblendende Punkte der vorigen Ansicht
    this.leaving = this.leaving.filter((p) => {
      p.alpha -= p.alpha * fade + 0.01;
      if (p.alpha <= 0.02) return false;
      animating = true;
      ctx.beginPath();
      ctx.arc(p.x, p.y, p.size, 0, Math.PI * 2);
      ctx.fillStyle = `rgba(${colorOf(p.category)},${p.alpha * 0.8})`;
      ctx.fill();
      return true;
    });

    // erst der Staub, damit die Geschichten-Punkte obenauf liegen
    for (const s of this.dust) {
      const w = s.state;
      const l = positions[stateIndex.get(w)!];
      s.alpha += (1 - s.alpha) * fade * 0.6;
      const vis = dimFactor(w) * s.alpha * otherDim;
      if (vis < 0.02) continue;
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
      ctx.fillStyle = `rgba(${colorOf(s.category)},${(0.18 + front * 0.42) * vis})`;
      ctx.fillRect(sx, sy, size, size);
    }

    // feine Linien zwischen den Punkten der Geschichte im Fokus (unter den Punkten, Stand des letzten Bilds)
    if (focusOn !== null) {
      const own = this.dots.filter((d) => d.id === focusOn && d.alpha > 0.3 && d.sx > -900);
      const hoveredDot = this.hoverDot >= 0 ? this.dots[this.hoverDot] : null;
      const anchor = hoveredDot && hoveredDot.id === focusOn ? hoveredDot : own[0];
      if (anchor) {
        ctx.strokeStyle = `rgba(${ink},${0.45 * fFocus})`;
        ctx.lineWidth = 1;
        for (const d of own) {
          if (d === anchor) continue;
          ctx.beginPath();
          ctx.moveTo(anchor.sx, anchor.sy);
          ctx.lineTo(d.sx, d.sy);
          ctx.stroke();
        }
      }
    }

    const hovered = this.hover >= 0 ? this.states[this.hover] : null;
    const openId = this.selected()?.id ?? null;
    this.dots.forEach((p, i) => {
      const w = p.state;
      const l = positions[stateIndex.get(w)!];
      p.alpha += (1 - p.alpha) * fade;
      if (1 - p.alpha > 0.01) animating = true;
      const own = focusOn !== null && p.id === focusOn;
      const vis = dimFactor(w) * p.alpha * (own ? 1 : otherDim);
      const x1 = p.ux * cosY + p.uz * sinY;
      const z1 = -p.ux * sinY + p.uz * cosY;
      const y2 = p.uy * cosP - z1 * sinP;
      const z2 = p.uy * sinP + z1 * cosP;
      const perspective = PERSPECTIVE / (PERSPECTIVE - (l.z + z2 * l.r));
      const tx = mx + (l.x + x1 * l.r) * perspective;
      const ty = my + (l.y + y2 * l.r) * perspective;

      // nach einem Wechsel: an der alten Stelle beginnen, die Feder zieht zur neuen
      if (p.from) {
        p.ox = p.from.x - tx;
        p.oy = p.from.y - ty;
        p.from = null;
      }
      if (!this.reducedMotion) {
        p.vx += -p.ox * spring * dt;
        p.vy += -p.oy * spring * dt;
        p.vx *= Math.pow(0.88, dt);
        p.vy *= Math.pow(0.88, dt);
        p.ox += p.vx * dt;
        p.oy += p.vy * dt;
        if (Math.abs(p.ox) + Math.abs(p.oy) > 0.5) animating = true;
      } else {
        p.ox = p.oy = 0;
      }
      p.sx = tx + p.ox + Math.sin(t * 0.7 + p.seed) * drift;
      p.sy = ty + p.oy + Math.cos(t * 0.55 + p.seed * 1.7) * drift;
      if (vis < 0.02) return;

      const front = Math.max(0, Math.min(1, (z2 + 1) / 2));
      // Geschichte im Fokus und die geoeffnete Geschichte (in jedem ihrer Cluster) hervorheben
      const marked = (fid !== null && p.id === fid) || p.id === openId;
      const lifted = w === hovered && this.hoverDot < 0 && fid === null;
      p.size = (1.8 + front * 1.8) * perspective * (marked ? 1.7 : lifted ? 1.15 : 1);
      const color = colorOf(p.category);

      ctx.beginPath();
      ctx.arc(p.sx, p.sy, p.size, 0, Math.PI * 2);
      ctx.fillStyle = `rgba(${color},${(0.35 + front * 0.65) * vis})`;
      ctx.fill();

      // einzelnes Schimmern; hervorgehobene Punkte leuchten immer
      const shine = marked ? 1 : p.glows ? shimmer(t, p.seed) * (0.4 + front * 0.6) : 0;
      drawGlow(ctx, p.sx, p.sy, 8 + p.size * 4, color, shine * vis, !light);

      if (marked) {
        ctx.beginPath();
        ctx.arc(p.sx, p.sy, p.size + 5, 0, Math.PI * 2);
        ctx.strokeStyle = `rgba(${color},${0.9 * vis})`;
        ctx.lineWidth = 1.5;
        ctx.stroke();
      }
    });

    // Labels ueber den Clustern (Zuordnung ueber data-key, die DOM-Liste kann kurz hinterherhinken)
    const byKey = new Map(this.states.map((s) => [s.cluster.key, s]));
    this.labelRefs?.forEach((ref) => {
      const el = ref.nativeElement;
      const w = byKey.get(el.dataset['key'] ?? '');
      if (!w) {
        el.style.visibility = 'hidden';
        return;
      }
      const top = w.fill ? w.cy - w.r - 18 : w.cy - w.r * 0.75;
      el.style.transform = `translate(${w.cx}px, ${top}px) translate(-50%, -100%)`;
      // Gruppen ohne die Geschichte im Fokus treten etwas zurueck
      const inFocus = focusOn === null || w.cluster.ids.includes(focusOn);
      const opacity = w.appear * (1 - w.dim * 0.6) * (inFocus ? 1 : 1 - 0.5 * fFocus);
      el.style.opacity = String(opacity);
      el.style.visibility = opacity < 0.05 ? 'hidden' : 'visible';
    });

    return animating;
  }
}
