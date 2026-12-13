import { Injectable, WritableSignal, computed, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { Observable, switchMap, tap } from 'rxjs';
import { Api, CategoryOption, CheckResult, Finding, Option, Options, StoryCreated } from '../api';

/** Grenzen wie im Backend */
export const MIN_CHARS = 20;
export const MAX_CHARS = 5000;
export const MAX_CATEGORIES = 3;
export const MAX_PLATFORMS = 3;

/** Ein Stueck Text fuer die Markierung der Funde (finding = markierte Stelle) */
export interface Segment {
  text: string;
  finding?: Finding;
}

/** Anzeige, wenn eine Frage nicht beantwortet wurde */
export const NONE = 'keine Angabe';

/** Block der Uebersicht vor dem Absenden; step = Schritt zum Aendern */
export interface SummaryBlock {
  title: string;
  step: number;
  rows: { label: string; value: string }[];
}

/** Abschnitt der Leiste: umfasst die Schritte first bis last */
export interface Section {
  name: string;
  first: number;
  last: number;
}

export const SECTIONS: Section[] = [
  { name: 'Erzählen', first: 1, last: 3 },
  { name: 'Weitere Fragen', first: 4, last: 8 },
  { name: 'Nachlesen & Absenden', first: 9, last: 9 },
  { name: 'Hilfsangebote', first: 10, last: 11 },
];

/**
 * Zustand und Ablauf von "Geschichte teilen", angebunden ans Backend. Gilt fuer genau einen
 * Dialog (wird in ShareDialog bereitgestellt); alle Schritt-Komponenten teilen ihn sich.
 * Schritte:
 * 1 Einverstaendnis, 2 Erzaehlen, 3 Pruefen/Anonymisieren, 4-7 Fragen, 8 Kategorien,
 * 9 Nachlesen & Absenden, nach dem Absenden 10 Danke mit Loesch-Code, 11 Hilfsangebote.
 * Die Leiste oben fasst die Schritte zu Abschnitten zusammen; vor dem Absenden kann jeder
 * erreichbare Abschnitt direkt angesprungen werden.
 */
@Injectable()
export class ShareForm {
  private readonly api = inject(Api);

  /** aktueller Schritt (siehe Kommentar oben) */
  readonly step = signal(1);
  readonly consent = signal(false);
  /** laeuft gerade eine Anfrage ans Backend? */
  readonly busy = signal(false);
  /** Fehlermeldung fuer die Person (Eingaben bleiben erhalten) */
  readonly error = signal<string | null>(null);

  // ---------- Text und Fragen ----------
  readonly options = signal<Options | null>(null);
  readonly optionsFailed = signal(false);

  /** Waehlbare Kategorien: alle Unterkategorien, dazu Hauptkategorien ohne Unterkategorien
   *  ("Sonstige"). parent = Name der Hauptkategorie (bestimmt die Farbe). */
  readonly selectableCategories = computed<(CategoryOption & { parent: string })[]>(() =>
    (this.options()?.categories ?? []).flatMap((g) =>
      g.subcategories.length
        ? g.subcategories.map((s) => ({ ...s, parent: g.name }))
        : [{ id: g.id, name: g.name, description: g.description, parent: g.name }],
    ),
  );
  readonly story = signal('');
  readonly genderId = signal<number | null>(null);
  readonly ageGroupId = signal<number | null>(null);
  readonly onlyDigital = signal<boolean | null>(null);
  readonly relationId = signal<number | null>(null);
  readonly ongoing = signal<boolean | null>(null);
  readonly timeSinceId = signal<number | null>(null);
  readonly frequencyId = signal<number | null>(null);
  /** Hilfe-Tabelle: Stelle -> Bewertung */
  readonly help = signal<Record<number, number>>({});
  readonly platformIds = signal<ReadonlySet<number>>(new Set());

  // ---------- Schritt 3: Pruefen ----------
  readonly checkResult = signal<CheckResult | null>(null);
  /** Text, zu dem checkResult gehoert (aendert sich der Text, muss neu geprueft werden) */
  private readonly checkedText = signal<string | null>(null);
  /** Text wird gerade auf der Pruefseite bearbeitet */
  readonly editing = signal(false);
  /** Funde, die stehen bleiben sollen (Fehlalarme), als Text */
  readonly keep = signal<ReadonlySet<string>>(new Set());
  /** wie viele Stellen beim letzten automatischen Ersetzen ersetzt wurden */
  readonly replacedCount = signal<number | null>(null);

  // ---------- Schritt 8: Kategorien ----------
  readonly selectedCategories = signal<ReadonlySet<number>>(new Set());
  readonly customCategory = signal('');
  /** Hinweis, wenn in der eigenen Kategorie z. B. ein Name steht */
  readonly customWarning = signal<string | null>(null);
  /** fuer welchen Text der Hinweis schon gezeigt wurde (zweites "Weiter" geht dann weiter) */
  private customWarnedFor: string | null = null;

  // ---------- Schritt 9 + Ende ----------
  /** Uebersicht schon einmal erreicht: dann fuehrt "Zur Übersicht" von jedem Schritt direkt zurueck */
  readonly reviewSeen = signal(false);
  readonly result = signal<StoryCreated | null>(null);
  readonly copied = signal(false);

  /** Text lang genug fuer die Pruefung? */
  readonly textReady = computed(() => this.story().trim().length >= MIN_CHARS);

  /** Aktueller Text ist geprueft und hat keine offenen Funde mehr: erst dann geht es zu den Fragen */
  readonly textClean = computed(
    () =>
      !this.editing() &&
      this.checkResult() !== null &&
      this.checkedText() === this.story() &&
      this.pendingFindings().length === 0,
  );

  /** Funde im Text, die noch ersetzt werden sollen (nicht abgewaehlt) */
  readonly pendingFindings = computed(() =>
    this.textFindings().filter((f) => !this.keep().has(f.text)),
  );

  /** Funde im Geschichtstext (nicht in der eigenen Kategorie) */
  readonly textFindings = computed(() =>
    (this.checkResult()?.findings ?? []).filter((f) => f.field === 'text'),
  );

  /** Text in Stuecke zerlegt, damit die Funde markiert werden koennen */
  readonly segments = computed<Segment[]>(() => {
    const text = this.story();
    const findings = [...this.textFindings()].sort((a, b) => a.start - b.start);
    const parts: Segment[] = [];
    let pos = 0;
    for (const f of findings) {
      if (f.start < pos) continue; // Ueberschneidungen ueberspringen (sollte es nicht geben)
      if (f.start > pos) parts.push({ text: text.slice(pos, f.start) });
      parts.push({ text: text.slice(f.start, f.end), finding: f });
      pos = f.end;
    }
    if (pos < text.length) parts.push({ text: text.slice(pos) });
    return parts;
  });

  /** Alle Angaben zum Nachlesen vor dem Absenden */
  readonly summary = computed<SummaryBlock[]>(() => {
    const o = this.options();
    const name = (list: Option[] | undefined, id: number | null) =>
      (id !== null && list?.find((x) => x.id === id)?.name) || NONE;
    const names = (list: Option[] | undefined, ids: Iterable<number>) =>
      [...ids].map((id) => name(list, id)).join(', ') || NONE;
    const help = Object.entries(this.help())
      .map(
        ([source, rating]) =>
          `${name(o?.help_sources, Number(source))}: ${name(o?.help_ratings, rating)}`,
      )
      .join(' · ');
    const custom = this.customCategory().trim();
    const categories = [
      ...[...this.selectedCategories()].map((id) => name(this.selectableCategories(), id)),
      ...(custom ? [`${custom} (eigene)`] : []),
    ];
    return [
      {
        title: 'Über dich',
        step: 4,
        rows: [
          { label: 'Geschlecht', value: name(o?.genders, this.genderId()) },
          { label: 'Alter', value: name(o?.age_groups, this.ageGroupId()) },
        ],
      },
      {
        title: 'Was passiert ist',
        step: 5,
        rows: [
          {
            label: 'Nur digital?',
            value:
              this.onlyDigital() === null ? NONE : this.onlyDigital() ? 'Ja' : 'Nein, auch analog',
          },
          { label: 'Plattformen', value: names(o?.platforms, this.platformIds()) },
          { label: 'Täter*innen', value: name(o?.perpetrator_relations, this.relationId()) },
        ],
      },
      {
        title: 'Wann und wie oft',
        step: 6,
        rows: [
          {
            label: 'Zeitraum',
            value:
              this.ongoing() === null
                ? NONE
                : this.ongoing()
                  ? 'Dauert noch an'
                  : 'Liegt in der Vergangenheit',
          },
          ...(this.ongoing() === false
            ? [{ label: 'Wie lange her', value: name(o?.time_since, this.timeSinceId()) }]
            : []),
          { label: 'Häufigkeit', value: name(o?.frequencies, this.frequencyId()) },
        ],
      },
      {
        title: 'Hilfe, die du genutzt hast',
        step: 7,
        rows: [{ label: 'Hilfe', value: help || NONE }],
      },
      {
        title: 'Kategorie',
        step: 8,
        rows: [{ label: 'Kategorie', value: categories.join(', ') || NONE }],
      },
    ];
  });

  /** Anzahl gewaehlter Kategorien inkl. eigener (max. 3) */
  readonly categoryCount = computed(
    () => this.selectedCategories().size + (this.customCategory().trim() ? 1 : 0),
  );

  /** Kategorie-Vorschlaege aus der letzten Pruefung (ohne "Sonstige") */
  readonly suggestions = computed(() =>
    (this.checkResult()?.suggested_categories ?? []).filter((s) => s.name !== 'Sonstige'),
  );

  /** Begruendung fuer die Vorschlaege, z. B. "verfolgt" und "Standort" */
  readonly suggestionReason = computed(() => {
    const words = [...new Set(this.suggestions().flatMap((s) => s.matched_keywords))].slice(0, 3);
    return words.map((w) => `„${w}“`).join(', ');
  });

  /** zuerst gewaehlte Kategorie fuer die Vorschau (mit Hauptkategorie fuer die Farbe) */
  readonly firstCategory = computed(() => {
    const [first] = this.selectedCategories();
    return this.selectableCategories().find((c) => c.id === first);
  });

  /** Alles zuruecksetzen (neue Geschichte) */
  reset(): void {
    this.step.set(1);
    this.consent.set(false);
    this.busy.set(false);
    this.error.set(null);
    this.story.set('');
    for (const s of [
      this.genderId,
      this.ageGroupId,
      this.relationId,
      this.timeSinceId,
      this.frequencyId,
    ])
      s.set(null);
    this.onlyDigital.set(null);
    this.ongoing.set(null);
    this.help.set({});
    this.platformIds.set(new Set());
    this.checkResult.set(null);
    this.checkedText.set(null);
    this.editing.set(false);
    this.keep.set(new Set());
    this.replacedCount.set(null);
    this.selectedCategories.set(new Set());
    this.customCategory.set('');
    this.customWarning.set(null);
    this.customWarnedFor = null;
    this.reviewSeen.set(false);
    this.result.set(null);
    this.copied.set(false);
  }

  loadOptions(): void {
    this.optionsFailed.set(false);
    this.api.options().subscribe({
      next: (o) => this.options.set(o),
      error: () => this.optionsFailed.set(true),
    });
  }

  // ---------- Navigation ----------

  /** Darf Schritt n angesprungen werden? Ohne Einverstaendnis, Text und Pruefung geht es nicht weiter. */
  reachable(n: number): boolean {
    // nach dem Absenden kann nichts mehr geaendert werden
    if (this.result() || n > 9) return false;
    if (n <= 1) return true;
    if (!this.consent()) return false;
    if (n === 2) return true;
    if (!this.textReady()) return false;
    if (n === 3) return true;
    return this.textClean();
  }

  /** Wie weit ein Abschnitt erledigt ist, von 0 bis 1 (fuer den Strich in der Leiste) */
  sectionProgress(s: Section): number {
    const step = this.step();
    if (step > s.last) return 1;
    if (step < s.first) return 0;
    return (step - s.first + 1) / (s.last - s.first + 1);
  }

  /** Direkt zu einem Schritt wechseln (Leiste: Anfang eines Abschnitts) */
  goTo(n: number): void {
    if (this.busy() || n === this.step() || !this.reachable(n)) return;
    this.error.set(null);
    this.editing.set(false);
    if (n === 3 && this.checkedText() !== this.story()) {
      // Text neu oder geaendert: erst pruefen
      this.runCheck(() => this.step.set(3));
    } else if (n === 9) {
      this.leaveCategories();
    } else {
      this.step.set(n);
    }
  }

  /** Aus der Uebersicht zu einem Schritt springen; beim Text gleich das Bearbeiten oeffnen */
  editFromSummary(n: number): void {
    this.error.set(null);
    this.step.set(n);
    if (n === 3) this.editText();
  }

  /** "Zur Übersicht": direkt zurueck zum Absenden */
  toReview(): void {
    this.goTo(9);
  }

  next(): void {
    this.error.set(null);
    switch (this.step()) {
      case 2:
        this.goTo(3);
        break;
      case 3:
        if (this.editing() || this.checkedText() !== this.story()) {
          this.recheck();
        } else if (this.pendingFindings().length) {
          this.replaceFindings();
        } else {
          this.step.set(4);
        }
        break;
      case 8:
        this.leaveCategories();
        break;
      case 9:
        this.submit();
        break;
      default:
        this.step.update((s) => s + 1);
    }
  }

  back(): void {
    this.error.set(null);
    this.editing.set(false);
    this.step.update((s) => Math.max(1, s - 1));
  }

  /** "Text selbst aendern": Text direkt auf der Pruefseite bearbeiten */
  editText(): void {
    this.error.set(null);
    this.replacedCount.set(null);
    this.editing.set(true);
  }

  canContinue(): boolean {
    if (this.busy()) return false;
    switch (this.step()) {
      case 1:
        return this.consent();
      case 2:
      case 3:
        return this.textReady();
      case 8:
        return this.categoryCount() <= MAX_CATEGORIES;
      default:
        return true;
    }
  }

  /** Beschriftung des Hauptknopfs */
  nextLabel(): string {
    switch (this.step()) {
      case 1:
        return 'Los geht’s';
      case 2:
        return 'Text prüfen';
      case 3:
        if (this.editing() || this.checkedText() !== this.story()) return 'Erneut prüfen';
        return this.pendingFindings().length ? 'Markierte Stellen ersetzen' : 'Weiter';
      case 9:
        return 'Absenden';
      default:
        return 'Weiter';
    }
  }

  // ---------- Schritt 4-7: Fragen ----------

  /** Einfachauswahl: nochmal klicken hebt die Auswahl auf */
  choose<T>(target: WritableSignal<T | null>, value: T): void {
    target.set(target() === value ? null : value);
  }

  chooseOngoing(value: boolean): void {
    this.choose(this.ongoing, value);
    // "Wie lange her" gibt es nur, wenn die Erfahrung vorbei ist
    if (this.ongoing() !== false) this.timeSinceId.set(null);
  }

  chooseHelp(sourceId: number, ratingId: number): void {
    this.help.update((h) => {
      const updated = { ...h };
      if (updated[sourceId] === ratingId) delete updated[sourceId];
      else updated[sourceId] = ratingId;
      return updated;
    });
  }

  togglePlatform(id: number): void {
    this.platformIds.update((set) => toggle(set, id, MAX_PLATFORMS));
  }

  // ---------- Schritt 3: Pruefen und Anonymisieren ----------

  /** Text pruefen; danach weiter (z. B. zu Schritt 3) */
  private runCheck(then?: () => void): void {
    const text = this.story();
    this.request(this.api.check({ text }), (r) => {
      this.checkResult.set(r);
      this.checkedText.set(text);
      then?.();
    });
  }

  /** bearbeiteten Text auf der Pruefseite erneut pruefen */
  private recheck(): void {
    this.replacedCount.set(null);
    this.runCheck(() => this.editing.set(false));
  }

  /** Haekchen "ersetzen" an/aus: abgewaehlte Funde bleiben stehen */
  toggleKeep(text: string): void {
    this.keep.update((set) => toggle(set, text));
  }

  /** markierte Stellen automatisch ersetzen lassen, dann den neuen Text erneut pruefen */
  private replaceFindings(): void {
    const keep = [...this.keep()];
    this.request(
      this.api.anonymize(this.story(), keep).pipe(
        tap((r) => {
          this.story.set(r.text);
          this.replacedCount.set(r.replaced.length);
        }),
        switchMap((r) => this.api.check({ text: r.text })),
      ),
      (r) => {
        this.checkResult.set(r);
        this.checkedText.set(this.story());
      },
    );
  }

  // ---------- Schritt 8: Kategorien ----------

  toggleCategory(id: number): void {
    const set = this.selectedCategories();
    // Grenze: max. 3 inkl. eigener Kategorie
    if (!set.has(id) && this.categoryCount() >= MAX_CATEGORIES) return;
    this.selectedCategories.set(toggle(set, id));
  }

  setCustomCategory(value: string): void {
    this.customCategory.set(value);
    this.customWarning.set(null);
  }

  /** Eigene Kategorie pruefen (einmal Hinweis zeigen), dann Hilfsangebote laden */
  private leaveCategories(): void {
    const custom = this.customCategory().trim();
    if (custom && custom !== this.customWarnedFor) {
      this.request(this.api.check({ custom_category: custom }), (r) => {
        const warning = r.warnings.find((w) => w.code === 'custom_category_pii');
        if (warning) {
          this.customWarnedFor = custom;
          this.customWarning.set(
            `${warning.message} Du kannst sie ändern oder trotzdem weitergehen.`,
          );
          this.step.set(8);
        } else {
          this.showReview();
        }
      });
    } else {
      this.showReview();
    }
  }

  private showReview(): void {
    this.reviewSeen.set(true);
    this.step.set(9);
  }

  // ---------- Schritt 9: Absenden ----------

  private submit(): void {
    const help = Object.entries(this.help()).map(([source, rating]) => ({
      help_source_id: Number(source),
      help_rating_id: rating,
    }));
    this.request(
      this.api.createStory({
        text: this.story().trim(),
        gender_id: this.genderId(),
        age_group_id: this.ageGroupId(),
        perpetrator_relation_id: this.relationId(),
        only_digital: this.onlyDigital(),
        ongoing: this.ongoing(),
        time_since_id: this.ongoing() === true ? null : this.timeSinceId(),
        frequency_id: this.frequencyId(),
        category_ids: [...this.selectedCategories()],
        custom_category: this.customCategory().trim() || null,
        help,
        platform_ids: [...this.platformIds()],
      }),
      (created) => {
        this.result.set(created);
        this.step.set(10);
      },
    );
  }

  // ---------- Nach dem Absenden: 10 Danke, 11 Hilfsangebote ----------

  showHelpOffers(): void {
    this.step.set(11);
  }

  showDeleteCode(): void {
    this.step.set(10);
  }

  /** Loesch-Code in die Zwischenablage kopieren */
  copyCode(code: string): void {
    navigator.clipboard?.writeText(code).then(
      () => this.copied.set(true),
      () => this.copied.set(false),
    );
  }

  /** Anfrage ans Backend mit Ladezustand und verstaendlicher Fehlermeldung */
  private request<T>(call: Observable<T>, done: (value: T) => void): void {
    this.busy.set(true);
    this.error.set(null);
    call.subscribe({
      next: (value) => {
        this.busy.set(false);
        done(value);
      },
      error: (e: HttpErrorResponse) => {
        this.busy.set(false);
        this.error.set(errorMessage(e));
      },
    });
  }
}

/** Element hinzufuegen oder entfernen; mit max wird nichts hinzugefuegt, wenn die Grenze erreicht ist */
function toggle<T>(set: ReadonlySet<T>, value: T, max = Infinity): ReadonlySet<T> {
  const updated = new Set(set);
  if (updated.has(value)) updated.delete(value);
  else if (updated.size < max) updated.add(value);
  return updated;
}

/** Fehler des Backends in einen Satz fuer die Person uebersetzen */
function errorMessage(e: HttpErrorResponse): string {
  if (e.status === 0) {
    return 'Keine Verbindung zum Server. Deine Eingaben bleiben erhalten, versuch es gleich noch einmal.';
  }
  if (e.status === 422) {
    const detail = e.error?.detail;
    if (typeof detail === 'string') return detail;
    // Pydantic-Fehlerliste: erste Meldung ohne "Value error," zeigen
    const msg = Array.isArray(detail) ? String(detail[0]?.msg ?? '') : '';
    return (
      msg.replace(/^Value error,\s*/, '') || 'Eine Angabe passt nicht. Bitte prüfe deine Eingaben.'
    );
  }
  return 'Da ist etwas schiefgegangen. Deine Eingaben bleiben erhalten, versuch es gleich noch einmal.';
}
