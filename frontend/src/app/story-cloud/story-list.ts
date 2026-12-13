import {
  ChangeDetectionStrategy, Component, ElementRef, OnDestroy, OnInit, computed, effect, inject, input, output,
  signal, untracked,
} from '@angular/core';
import { Api, Options, StoryDetail } from '../api';
import { Story, formatDate, storyFacts } from '../story-data';
import { StoryTag, storyTagsFor } from './cloud-groups';
import { StorySummaries } from './story-summaries';
import { Typewriter, prefersReducedMotion } from './typewriter';

/** Ein Abschnitt der Liste: eine Gruppe der Wolke */
export interface ListSection {
  /** eindeutig je Ansicht (neue Ansicht = "Mehr laden" faengt von vorn an) */
  key: string;
  /** Kuerzel des Clusters (fuer "Alle ansehen") */
  cluster: string;
  /** Ueberschrift; null = keine (die Gruppe steht schon in den Brotkrumen) */
  heading: string | null;
  color: string | null;
  /** Geschichten der Gruppe (jede einmal) */
  ids: number[];
  /** so viele Geschichten zuerst */
  limit: number;
  /** true = Uebersicht: statt "Mehr laden" fuehrt "Alle ansehen" in die Gruppe */
  openable: boolean;
}

/** Eine Geschichte in der Liste */
interface ListItem {
  id: number;
  date: string;
  /** Textanfang (bei Beispielen der ganze Text) */
  preview: string;
  /** true = der Textanfang ist gekuerzt */
  cut: boolean;
  tags: StoryTag[];
  example: boolean;
}

/** so viele weitere Geschichten je Klick auf "Mehr laden" */
const MORE_STEP = 20;

/**
 * Listenansicht: dieselben Gruppen wie die Wolke, als Text. Je Geschichte Datum, Schlagwoerter und
 * Textanfang; "Weiterlesen" klappt den ganzen Text auf (Buchstabe fuer Buchstabe).
 */
@Component({
  selector: 'app-story-list',
  templateUrl: './story-list.html',
  styleUrl: './story-list.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { role: 'region', 'aria-label': 'Geschichten-Liste' },
})
export class StoryListView implements OnInit, OnDestroy {
  private readonly api = inject(Api);
  private readonly summaries = inject(StorySummaries);
  private readonly host = inject(ElementRef<HTMLElement>);

  readonly sections = input.required<ListSection[]>();
  /** Beispiele, wenn das Backend nicht erreichbar ist (sonst null) */
  readonly examples = input<Story[] | null>(null);
  readonly options = input<Options | null>(null);
  /** Farbe einer Gewaltform (wie in der Wolke) */
  readonly color = input.required<(category: string) => string>();

  /** "Alle ansehen": Gruppe oeffnen */
  readonly openGroup = output<string>();
  /** Schlagwort angeklickt */
  readonly tagClicked = output<StoryTag>();

  protected readonly loading = computed(() => !this.examples() && this.summaries.state() !== 'done');
  protected readonly failed = computed(() => !this.examples() && this.summaries.state() === 'failed');

  /** Geschichten je id mit Rang (0 = neueste) */
  private readonly items = computed(() => {
    const examples = this.examples();
    const options = this.options();
    const m = new Map<number, { item: ListItem; rank: number }>();
    if (examples) {
      examples.forEach((s, rank) => {
        if (m.has(s.id)) return;
        m.set(s.id, {
          rank,
          item: {
            id: s.id, date: 'Erfundenes Beispiel', preview: s.text, cut: false,
            tags: storyTagsFor([s.category], s.subcategories, options), example: true,
          },
        });
      });
      return m;
    }
    for (const [id, { summary: s, rank }] of this.summaries.byId()) {
      m.set(id, {
        rank,
        item: {
          id, date: formatDate(s.created_on), preview: s.preview, cut: s.preview.endsWith('…'),
          tags: storyTagsFor(s.categories, s.subcategories, options), example: false,
        },
      });
    }
    return m;
  });

  /** zusaetzlich aufgeklappte Anzahl je Abschnitt ("Mehr laden") */
  private readonly extra = signal<ReadonlyMap<string, number>>(new Map());

  /** Abschnitte mit ihren sichtbaren Geschichten, neueste zuerst */
  protected readonly view = computed(() => {
    const items = this.items();
    const extra = this.extra();
    return this.sections().map((sec) => {
      const all = sec.ids
        .map((id) => items.get(id))
        .filter((x): x is { item: ListItem; rank: number } => !!x)
        .sort((a, b) => a.rank - b.rank)
        .map((x) => x.item);
      const count = sec.openable ? sec.limit : sec.limit + (extra.get(sec.key) ?? 0);
      return { ...sec, items: all.slice(0, count), total: sec.ids.length, rest: Math.max(0, all.length - count) };
    });
  });

  // ---------- aufgeklappte Geschichte ----------

  protected readonly openId = signal<number | null>(null);
  protected readonly detail = signal<StoryDetail | null>(null);
  protected readonly detailFailed = signal(false);
  private readonly typer = new Typewriter(prefersReducedMotion);
  protected readonly typed = this.typer.typed;
  protected readonly facts = storyFacts;

  constructor() {
    // neue Gruppe oder Unterkategorie: Liste beginnt wieder oben
    let lastKeys = '';
    effect(() => {
      const keys = this.sections().map((s) => s.key).join('|');
      untracked(() => {
        if (lastKeys && keys !== lastKeys) this.host.nativeElement.scrollTop = 0;
        lastKeys = keys;
      });
    });
  }

  ngOnInit(): void {
    if (!this.examples()) this.summaries.load();
  }

  ngOnDestroy(): void {
    this.typer.stop();
  }

  protected more(key: string): void {
    const m = new Map(this.extra());
    m.set(key, (m.get(key) ?? 0) + MORE_STEP);
    this.extra.set(m);
  }

  /** Weiterlesen / Weniger: eine Geschichte zur Zeit aufgeklappt */
  protected toggle(item: ListItem): void {
    if (this.openId() === item.id) {
      this.openId.set(null);
      this.typer.stop();
      return;
    }
    this.openId.set(item.id);
    this.detail.set(null);
    this.detailFailed.set(false);
    if (item.example) {
      this.typer.run(item.preview, item.preview.length);
      return;
    }
    // der Textanfang steht schon da: getippt wird nur der Rest
    const shown = item.preview.replace(/\s*…$/, '');
    this.typer.run(shown, shown.length);
    this.api.story(item.id).subscribe({
      next: (d) => {
        if (this.openId() !== d.id) return;
        this.detail.set(d);
        this.typer.run(d.text, d.text.startsWith(shown) ? shown.length : 0);
      },
      error: () => {
        if (this.openId() === item.id) this.detailFailed.set(true);
      },
    });
  }

  protected finishTyping(): void {
    this.typer.finish();
  }
}
