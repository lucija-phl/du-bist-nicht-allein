import { TestBed, ComponentFixture } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, TestRequest, provideHttpClientTesting } from '@angular/common/http/testing';
import { App } from './app';
import { CloudPoint, Options } from './api';
import { quickExit } from './page';
import { By } from '@angular/platform-browser';
import { StoryCloud } from './story-cloud/story-cloud';
import { domain } from './help/help';
import { splitFirstSentence } from './help/offer-card/offer-card';

// ---------- Testdaten (so wie das Backend antwortet) ----------

const MAIN_CATEGORIES = [
  'Cybermobbing', 'Hatespeech', 'Cyberstalking', 'Datenmissbrauch', 'Bildmissbrauch', 'Sexualisierte Gewalt', 'Sonstige',
];
const SUBCATEGORIES: Record<string, string[]> = {
  Cybermobbing: ['Beleidigung', 'Ausgrenzung'],
  Cyberstalking: ['Ortung', 'Belästigung'],
  Bildmissbrauch: ['Bildbasierte Gewalt', 'Deepfakes'],
  Hatespeech: ['Diskriminierung'],
  Datenmissbrauch: ['Doxxing'],
};

const OPTIONS: Options = {
  genders: [{ id: 1, name: 'divers' }, { id: 3, name: 'weiblich' }],
  age_groups: [{ id: 3, name: '18-29' }],
  perpetrator_relations: [{ id: 4, name: 'Die Person/en ist/sind für mich fremd.' }],
  time_since: [{ id: 2, name: '<1 Monat' }],
  frequencies: [{ id: 1, name: 'täglich' }],
  help_sources: [{ id: 2, name: 'Freund*innen' }, { id: 6, name: 'Polizei' }],
  help_ratings: [{ id: 1, name: 'nicht in Anspruch genommen' }, { id: 2, name: 'hat geholfen' }],
  platforms: [{ id: 1, name: 'TikTok' }, { id: 2, name: 'Instagram' }, { id: 3, name: 'Snapchat' }, { id: 4, name: 'WhatsApp' }],
  // Hauptkategorien mit ein paar Unterkategorien; "Sonstige" hat keine
  categories: MAIN_CATEGORIES.map((name, i) => ({
    id: i + 1,
    name,
    description: `Erklärung zu ${name}`,
    subcategories: (SUBCATEGORIES[name] ?? []).map((name, j) => ({
      id: 100 + i * 10 + j,
      name,
      description: `Erklärung zu ${name}`,
    })),
  })),
};
/** id einer waehlbaren Kategorie (Unterkategorie oder "Sonstige") */
const categoryId = (name: string) =>
  OPTIONS.categories.flatMap((g) => [g, ...g.subcategories]).find((c) => c.name === name)!.id;

// Punkte der Wolke: nur id, Kategorien und Datum (kein Text)
const CLOUD: CloudPoint[] = [
  ...Array.from({ length: 25 }, (_, i) => ({
    id: i + 1,
    created_on: '2026-12-01',
    categories: ['Bildmissbrauch'],
    subcategories: ['Bildbasierte Gewalt'],
  })),
  {
    id: 100,
    created_on: '2026-11-02',
    categories: ['Hatespeech', 'Datenmissbrauch'],
    subcategories: ['Diskriminierung', 'Doxxing'],
  },
  // 5 weitere zu Datenmissbrauch (Doxxing); Hatespeech hat nur Geschichte 100
  ...Array.from({ length: 5 }, (_, i) => ({
    id: 200 + i,
    created_on: '2026-11-20',
    categories: ['Datenmissbrauch'],
    subcategories: ['Doxxing'],
  })),
];
/** Punkte mit diesen IDs (fuer gefilterte Antworten) */
const points = (ids: number[]) => CLOUD.filter((p) => ids.includes(p.id));
const range = (from: number, to: number) => Array.from({ length: to - from + 1 }, (_, i) => from + i);

const HELP_OFFERS = [{ id: 1, name: 'HateAid', url: 'https://hateaid.org', description: 'Beratung' }];

/** Beantwortet alle offenen Standard-Anfragen (Wolke, Hilfe-Seite, Formular-Optionen) */
function serveDefaults(http: HttpTestingController): void {
  for (let round = 0; round < 3; round++) {
    for (const req of http.match(() => true)) {
      const url = req.request.url;
      if (url.endsWith('/options')) req.flush(OPTIONS);
      else if (url.endsWith('/help-offers')) req.flush(HELP_OFFERS);
      else if (url.endsWith('/stories/cloud')) req.flush(CLOUD);
      // Zaehler oben: nur die Gesamtzahl wird gebraucht
      else if (url.endsWith('/stories') && req.request.method === 'GET') req.flush({ items: [], total: 26, limit: 1, offset: 0 });
      else throw new Error(`unerwartete Anfrage: ${req.request.method} ${url}`);
    }
  }
}

/** Genau eine offene Anfrage an diese Adresse (Endung) erwarten */
function expectOne(http: HttpTestingController, method: string, path: string): TestRequest {
  return http.expectOne((r) => r.method === method && r.url.endsWith(path));
}

describe('App', () => {
  let http: HttpTestingController;

  beforeEach(async () => {
    // die meisten Tests starten direkt auf der Seite, als waere die Inhaltswarnung schon bestaetigt
    sessionStorage.setItem('visit', JSON.stringify({ ageGroup: '18-plus' }));
    // Zustand der Wolke steht in der URL: jeder Test beginnt ohne
    history.replaceState(null, '', '/');
    await TestBed.configureTestingModule({
      imports: [App],
      providers: [provideHttpClient(), provideHttpClientTesting()],
    }).compileComponents();
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  /** Seite anzeigen und die Standard-Anfragen beantworten */
  async function render(): Promise<{ fixture: ComponentFixture<App>; el: HTMLElement }> {
    const fixture = TestBed.createComponent(App);
    fixture.detectChanges();
    serveDefaults(http);
    await fixture.whenStable();
    return { fixture, el: fixture.nativeElement as HTMLElement };
  }

  /** "Geschichte teilen" oeffnen; der Dialog laedt dabei die Formular-Optionen */
  async function openDialog(fixture: ComponentFixture<App>, el: HTMLElement): Promise<void> {
    el.querySelector<HTMLButtonElement>('.share > .button')!.click();
    serveDefaults(http);
    await fixture.whenStable();
  }

  it('should create the app', async () => {
    const { fixture } = await render();
    expect(fixture.componentInstance).toBeTruthy();
  });

  it('should show the help offers as collapsed cards under "Alle" and open them for a category', async () => {
    const { fixture, el } = await render();
    const cards = () => el.querySelectorAll('.offer-card');
    const toggle = () => el.querySelector<HTMLButtonElement>('.offer-toggle')!;
    expect(cards().length).toBe(1);
    // unter "Alle" zugeklappt: nur der Name
    expect(toggle().textContent).toContain('HateAid');
    expect(toggle().getAttribute('aria-expanded')).toBe('false');
    expect(el.querySelector('.offer-body')).toBeNull();

    // aktiv aufklappen
    toggle().click();
    await fixture.whenStable();
    expect(toggle().getAttribute('aria-expanded')).toBe('true');
    const body = () => el.querySelector('.offer-body')!;
    expect(body().textContent).toContain('Beratung');
    expect(body().querySelector('a')?.getAttribute('href')).toBe('https://hateaid.org');
    expect(body().textContent).toContain('hateaid.org ↗');
    // hilft bei allen Kategorien (der Test-Server liefert HateAid fuer jede): ein Hinweis statt 6 Punkten
    expect(body().querySelectorAll('.offer-tag').length).toBe(1);
    expect(body().querySelector('.offer-tag')?.textContent).toBe('Bei allen Formen digitaler Gewalt');

    // zurueck zu "Alle": wieder zu; bei einer Kategorie: gleich aufgeklappt
    const chip = (name: string) =>
      Array.from(el.querySelectorAll<HTMLButtonElement>('.help .chip')).find((b) => b.textContent?.trim() === name)!;
    chip('Alle').click();
    await fixture.whenStable();
    expect(el.querySelector('.offer-body')).toBeNull();
    chip('Bildmissbrauch').click();
    await fixture.whenStable();
    expect(chip('Bildmissbrauch').getAttribute('aria-pressed')).toBe('true');
    expect(cards().length).toBe(1);
    expect(toggle().getAttribute('aria-expanded')).toBe('true');
    expect(el.querySelector('.offer-body')).not.toBeNull();
    chip('Alle').click();
    await fixture.whenStable();
    expect(chip('Alle').getAttribute('aria-pressed')).toBe('true');
    expect(el.querySelector('.offer-body')).toBeNull();
  });

  it('should show only the most important hotlines', async () => {
    const { el } = await render();
    const rows = Array.from(el.querySelectorAll<HTMLAnchorElement>('.help .number-row'));
    expect(rows.map((r) => r.getAttribute('href'))).toEqual(['tel:110', 'tel:08001110111', 'tel:116016']);
    expect(el.querySelector('.help h3')?.textContent).toBe('Rund um die Uhr erreichbar');
  });

  it('should split off the first sentence of a help offer', () => {
    expect(splitFirstSentence('Das hier ist ein ganz normaler erster Satz. Zweiter Satz.')).toEqual([
      'Das hier ist ein ganz normaler erster Satz.',
      'Zweiter Satz.',
    ]);
    // zu kurz: der naechste Satz kommt dazu
    expect(splitFirstSentence('In einer Krise? Beratung per Chat, rund um die Uhr. Mehr.')[0]).toBe(
      'In einer Krise? Beratung per Chat, rund um die Uhr.',
    );
    expect(splitFirstSentence('Bilder, die ab deinem 18. Geburtstag entstanden sind.')[1]).toBe('');
    expect(splitFirstSentence('Nur ein Satz, z.B. so.')).toEqual(['Nur ein Satz, z.B. so.', '']);
    expect(splitFirstSentence('Hilfe bei vielem, z. B. Beratung und Begleitung. Und mehr.')[0]).toBe(
      'Hilfe bei vielem, z. B. Beratung und Begleitung.',
    );
  });

  it('should show the domain of a help offer', () => {
    expect(domain('https://www.hilfetelefon.de')).toBe('hilfetelefon.de');
  });

  it('should show the real number of stories and the introduction', async () => {
    const { el } = await render();
    expect(el.querySelector('.count')?.textContent?.replace(/\s+/g, ' ').trim()).toBe('26 Geschichten');
    expect(el.querySelector('.hero-intro')?.textContent).toContain('Wir freuen uns, dass du den Weg');
  });

  it('should hide the counter when the server is not reachable', async () => {
    const fixture = TestBed.createComponent(App);
    fixture.detectChanges();
    http.expectOne((r) => r.method === 'GET' && r.url.endsWith('/stories')).error(new ProgressEvent('error'));
    serveDefaults(http);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelector('.count')).toBeNull();
  });

  it('should hide the header when scrolling down and show it again when scrolling up', async () => {
    const { fixture, el } = await render();
    const scrollTo = async (y: number) => {
      Object.defineProperty(window, 'scrollY', { value: y, configurable: true });
      window.dispatchEvent(new Event('scroll'));
      await fixture.whenStable();
    };
    await scrollTo(600);
    expect(el.querySelector('.header')!.classList).toContain('hidden');
    expect(el.querySelector('.quick-exit')!.classList).toContain('visible');
    // daneben der Hell/Dunkel-Schalter, er schaltet wie der im Header
    const mode = el.querySelector<HTMLButtonElement>('.quick-bar .quick-mode')!;
    expect(el.querySelector('.quick-bar')!.classList).toContain('visible');
    const before = mode.textContent?.trim();
    mode.click();
    await fixture.whenStable();
    expect(mode.textContent?.trim()).not.toBe(before);
    expect(el.querySelector('.header .mode-toggle')!.textContent?.trim()).toBe(mode.textContent?.trim());
    mode.click();
    await fixture.whenStable();

    await scrollTo(500);
    expect(el.querySelector('.header')!.classList).not.toContain('hidden');
    expect(el.querySelector('.quick-exit')!.classList).not.toContain('visible');
    await scrollTo(0);
  });

  it('should leave the page after pressing Escape twice quickly', async () => {
    await render();
    const leave = vi.spyOn(quickExit, 'leave').mockImplementation(() => {});
    document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));
    expect(leave).not.toHaveBeenCalled();
    document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));
    expect(leave).toHaveBeenCalledTimes(1);
    leave.mockRestore();
  });

  it('should show the floating dot next to "Deine Geschichte zählt"', async () => {
    const { el } = await render();
    expect(el.querySelector('#share app-floating-dot')).toBeTruthy();
  });

  it('should render headline', async () => {
    const { el } = await render();
    expect(el.querySelector('h1')?.textContent).toContain('Digitale Gewalt');
  });

  // ---------- Wolke ----------

  const labels = (el: HTMLElement) =>
    Array.from(el.querySelectorAll<HTMLElement>('.stage .label')).map((l) => l.textContent?.trim().replace(/\s+/g, ' '));
  const label = (el: HTMLElement, text: string) =>
    Array.from(el.querySelectorAll<HTMLButtonElement>('.stage button.label')).find((b) => b.textContent?.includes(text))!;
  const radio = (el: HTMLElement, scope: string, text: string) =>
    Array.from(el.querySelectorAll<HTMLLabelElement>(`${scope} .segment`))
      .find((l) => l.textContent?.trim() === text)!
      .querySelector('input')!;
  const escape = () => document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));
  /** Browser-Zurueck kommt in jsdom verzoegert als popstate an */
  const popstate = () => new Promise((r) => setTimeout(r, 30));

  it('should group by violence type without numbers and show every type, even small ones', async () => {
    const { el } = await render();
    // Startansicht: nur Namen der Oberkategorien, keine Zahlen; Hatespeech (1 Geschichte) einzeln
    expect(labels(el)).toEqual(['Hatespeech', 'Datenmissbrauch', 'Bildmissbrauch']);
    // Geschichte 100 liegt in Datenmissbrauch und Hatespeech
    // zweiter Satz im Hinweis ueber "Gruppieren nach"
    expect(el.querySelector('.toolbar .notice')?.textContent?.replace(/\s+/g, ' ').trim()).toBe(
      'Jeder Punkt ist eine Geschichte. Wähle eine Gruppe, um sie genauer anzusehen. Geschichten können mehreren Gruppen zugeordnet sein.',
    );
  });

  it('should drill down into a cluster and go back with Escape and browser history', async () => {
    const { fixture, el } = await render();
    label(el, 'Datenmissbrauch').click();
    await fixture.whenStable();
    expect(el.querySelector('.crumbs .current')?.textContent).toBe('Gewaltform: Datenmissbrauch');
    expect(location.search).toBe('?auswahl=datenmissbrauch');
    // Legende hebt die aktive Gewaltform hervor
    expect(el.querySelector('.legend li.active')?.textContent).toContain('Datenmissbrauch');
    expect(el.querySelectorAll('.legend li.dimmed').length).toBe(6);
    // Ebene 2: "keine" plus alle Dimensionen ausser Gewaltform
    const choices = Array.from(el.querySelectorAll('.grouping .segment')).map((l) => l.textContent?.trim());
    expect(choices).toEqual(['keine', 'Unterkategorie', 'Alter', 'Geschlecht', 'Plattform', 'Beziehung zu Täter*innen', 'Zeitraum']);

    escape();
    await popstate();
    await fixture.whenStable();
    expect(el.querySelector('.crumbs')).toBeNull();
    expect(location.search).toBe('');

    // Browser-Vor fuehrt wieder hinein
    history.forward();
    await popstate();
    await fixture.whenStable();
    expect(el.querySelector('.crumbs .current')?.textContent).toContain('Datenmissbrauch');
  });

  it('should group by another dimension, drill down, group again and highlight a sub cluster', async () => {
    const { fixture, el } = await render();
    radio(el, '.grouping', 'Alter').click();
    fixture.detectChanges();
    // die Werte pro Geschichte kommen ueber eine gefilterte Anfrage je Altersgruppe
    const age = expectOne(http, 'GET', '/stories/cloud');
    expect(age.request.params.getAll('age_group_id')).toEqual(['3']);
    age.flush(points(range(1, 10)));
    await fixture.whenStable();
    expect(labels(el)).toEqual(['18-29 · 32 %', 'keine Angabe · 68 %']);
    expect(location.search).toBe('?gruppe=alter');

    label(el, '18-29').click();
    await fixture.whenStable();
    expect(el.querySelector('.crumbs .current')?.textContent).toContain('Alter: 18-29 · 32 %');
    // Gewaltform ist auf Ebene 2 waehlbar, Alter nicht
    radio(el, '.grouping', 'Gewaltform').click();
    await fixture.whenStable();
    // nach Gewaltform gruppiert: wieder ohne Prozente
    expect(labels(el)).toEqual(['Bildmissbrauch']);
    expect(location.search).toBe('?gruppe=alter&auswahl=18-29&gruppe2=gewaltform');

    // Klick hebt hervor (keine Liste); Esc hebt es wieder auf
    label(el, 'Bildmissbrauch').click();
    await fixture.whenStable();
    expect(label(el, 'Bildmissbrauch').getAttribute('aria-pressed')).toBe('true');
    expect(el.querySelector('app-story-cloud .list')).toBeNull();
    escape();
    await fixture.whenStable();
    expect(label(el, 'Bildmissbrauch').getAttribute('aria-pressed')).toBe('false');
    expect(el.querySelector('.crumbs')).not.toBeNull();

    // zurueck zur Uebersicht: Gruppierung nach Alter bleibt
    el.querySelector<HTMLButtonElement>('.crumbs .back')!.click();
    await popstate();
    await fixture.whenStable();
    expect(labels(el)).toEqual(['18-29 · 32 %', 'keine Angabe · 68 %']);
    expect(location.search).toBe('?gruppe=alter');
  });

  it('should open a violence type from the legend and go back with a second click', async () => {
    const { fixture, el } = await render();
    const item = (name: string) =>
      Array.from(el.querySelectorAll<HTMLButtonElement>('.legend .legend-item')).find((b) => b.textContent?.includes(name))!;
    // ohne Geschichten nicht klickbar
    expect(item('Cybermobbing').disabled).toBe(true);
    item('Datenmissbrauch').click();
    await fixture.whenStable();
    expect(el.querySelector('.crumbs .current')?.textContent).toBe('Gewaltform: Datenmissbrauch');
    expect(item('Datenmissbrauch').getAttribute('aria-pressed')).toBe('true');
    // auch aus einer anderen Gewaltform heraus direkt wechseln
    item('Bildmissbrauch').click();
    await fixture.whenStable();
    expect(el.querySelector('.crumbs .current')?.textContent).toBe('Gewaltform: Bildmissbrauch');
    // zweiter Klick: zurueck zu allen Geschichten
    item('Bildmissbrauch').click();
    await popstate();
    await fixture.whenStable();
    expect(el.querySelector('.crumbs')).toBeNull();
    expect(item('Bildmissbrauch').getAttribute('aria-pressed')).toBe('false');
  });

  it('should keep the inner grouping and highlight when switching the violence type in the legend', async () => {
    const { fixture, el } = await render();
    const item = (name: string) =>
      Array.from(el.querySelectorAll<HTMLButtonElement>('.legend .legend-item')).find((b) => b.textContent?.includes(name))!;
    label(el, 'Bildmissbrauch').click();
    await fixture.whenStable();
    radio(el, '.grouping', 'Alter').click();
    fixture.detectChanges();
    expectOne(http, 'GET', '/stories/cloud').flush(points([...range(1, 10), 100]));
    await fixture.whenStable();
    label(el, '18-29').click();
    await fixture.whenStable();
    expect(label(el, '18-29').getAttribute('aria-pressed')).toBe('true');

    // andere Gewaltform: weiter nach Alter, 18-29 bleibt hervorgehoben (Geschichte 100 ist 18-29)
    item('Datenmissbrauch').click();
    await fixture.whenStable();
    expect(el.querySelector('.crumbs .current')?.textContent).toBe('Gewaltform: Datenmissbrauch');
    expect(location.search).toBe('?auswahl=datenmissbrauch&gruppe2=alter');
    expect(labels(el)).toEqual(['18-29 · 17 %', 'keine Angabe · 83 %']);
    expect(label(el, '18-29').getAttribute('aria-pressed')).toBe('true');
  });

  it('should switch to the violence type from another grouping and keep a valid inner grouping', async () => {
    const { fixture, el } = await render();
    const item = (name: string) =>
      Array.from(el.querySelectorAll<HTMLButtonElement>('.legend .legend-item')).find((b) => b.textContent?.includes(name))!;
    radio(el, '.grouping', 'Alter').click();
    fixture.detectChanges();
    expectOne(http, 'GET', '/stories/cloud').flush(points(range(1, 10)));
    await fixture.whenStable();
    label(el, '18-29').click();
    await fixture.whenStable();
    // innerhalb nach Gewaltform: geht in einer Gewaltform nicht, wird zu "keine"
    radio(el, '.grouping', 'Gewaltform').click();
    await fixture.whenStable();
    item('Bildmissbrauch').click();
    await fixture.whenStable();
    expect(el.querySelector('.crumbs .current')?.textContent).toBe('Gewaltform: Bildmissbrauch');
    expect(location.search).toBe('?auswahl=bildmissbrauch');
  });

  it('should keep a grouping from the overview when choosing a violence type in the legend', async () => {
    const { fixture, el } = await render();
    const item = (name: string) =>
      Array.from(el.querySelectorAll<HTMLButtonElement>('.legend .legend-item')).find((b) => b.textContent?.includes(name))!;
    radio(el, '.grouping', 'Zeitraum').click();
    fixture.detectChanges();
    // "dauert noch an" und der eine Zeitraum aus OPTIONS
    const reqs = http.match((r) => r.url.endsWith('/stories/cloud'));
    reqs.forEach((r, i) => r.flush(i === 0 ? points([1, 2, 200]) : points([3, 201, 202])));
    await fixture.whenStable();

    item('Datenmissbrauch').click();
    await fixture.whenStable();
    // nur Datenmissbrauch, weiter nach Zeitraum gruppiert (Anteile an deren 6 Geschichten)
    expect(el.querySelector('.crumbs .current')?.textContent).toBe('Gewaltform: Datenmissbrauch');
    expect(location.search).toBe('?auswahl=datenmissbrauch&gruppe2=zeitraum');
    expect(labels(el)).toEqual(['dauert noch an · 17 %', '<1 Monat · 33 %', 'keine Angabe · 50 %']);

    // Zurueck fuehrt wieder zur Uebersicht nach Zeitraum
    el.querySelector<HTMLButtonElement>('.crumbs .back')!.click();
    await popstate();
    await fixture.whenStable();
    expect(location.search).toBe('?gruppe=zeitraum');
  });

  it('should step through stories with the arrow keys, show their groups and open one with Enter', async () => {
    const { fixture, el } = await render();
    const canvas = el.querySelector<HTMLCanvasElement>('app-story-cloud canvas')!;
    const key = async (k: string) => {
      canvas.dispatchEvent(new KeyboardEvent('keydown', { key: k, bubbles: true, cancelable: true }));
      await fixture.whenStable();
    };
    const said = () => el.querySelector('app-story-cloud .sr-only[aria-live]')?.textContent?.trim();
    expect(canvas.getAttribute('tabindex')).toBe('0');

    // Reihenfolge der Gruppen: zuerst Hatespeech (Geschichte 100, liegt auch in Datenmissbrauch)
    await key('ArrowRight');
    expect(said()).toBe('Geschichte 1 von 31, liegt in: Hatespeech, Datenmissbrauch. Enter öffnet sie.');
    await key('End');
    expect(said()).toBe('Geschichte 31 von 31, liegt in: Bildmissbrauch. Enter öffnet sie.');
    await key('ArrowRight');
    expect(said()).toContain('Geschichte 1 von 31');

    // Enter oeffnet die Geschichte
    await key('Enter');
    expectOne(http, 'GET', '/stories/100').flush({
      id: 100, text: 'Text', created_on: '2026-11-02', gender: null, age_group: null, perpetrator_relation: null,
      only_digital: true, ongoing: false, time_since: null, frequency: null, categories: ['Hatespeech', 'Datenmissbrauch'],
      subcategories: [], platforms: [], help: [],
    });
    await fixture.whenStable();
    expect(el.querySelector('.popup')).not.toBeNull();

    // Esc schliesst das Popup, ein zweites Esc hebt die Hervorhebung auf
    escape();
    await popstate();
    await fixture.whenStable();
    expect(el.querySelector('.popup')).toBeNull();
    // zurueck in der Wolke bei derselben Geschichte; Esc hebt die Hervorhebung auf
    canvas.focus();
    await key('ArrowRight');
    expect(said()).toContain('Geschichte 2 von 31');
    escape();
    await fixture.whenStable();
    await key('ArrowRight');
    expect(said()).toContain('Geschichte 1 von 31');
  });

  it('should show title, subcategories and the definition next to an opened violence type', async () => {
    const { fixture, el } = await render();
    expect(el.querySelector('.info')).toBeNull();
    label(el, 'Bildmissbrauch').click();
    await fixture.whenStable();

    const info = () => el.querySelector('app-story-cloud .info');
    expect(info()?.querySelector('.info-title')?.textContent?.trim()).toBe('Bildmissbrauch');
    // Titel steht in der Spalte, nicht noch einmal ueber der Wolke
    expect(label(el, 'Bildmissbrauch').classList).toContain('in-info');
    // Unterkategorien der Gewaltform; ohne Geschichten nicht klickbar
    const subs = () => Array.from(info()!.querySelectorAll<HTMLButtonElement>('.info-sub'));
    expect(subs().map((b) => [b.textContent?.trim(), b.disabled])).toEqual([
      ['Bildbasierte Gewalt', false],
      ['Deepfakes', true],
    ]);
    // Erklaerung der Gewaltform (blendet ein)
    // waehrend der Ueberblendung blendet der alte Text noch aus (.leaving)
    const text = () => info()!.querySelector('.info-text:not(.leaving)')?.textContent?.replace(/\s+/g, ' ').trim();
    expect(text()).toBe('Erklärung zu Bildmissbrauch');

    // Klick auf eine Unterkategorie: innerhalb nach Unterkategorie, hervorgehoben, ihr eigener Text; Karte bleibt
    subs()[0].click();
    await fixture.whenStable();
    expect(location.search).toBe('?auswahl=bildmissbrauch&gruppe2=unterkategorie');
    expect(subs()[0].getAttribute('aria-pressed')).toBe('true');
    expect(label(el, 'Bildbasierte Gewalt').getAttribute('aria-pressed')).toBe('true');
    expect(info()!.querySelector('.info-text:not(.leaving) .info-heading')?.textContent?.trim()).toBe('Bildbasierte Gewalt');
    expect(info()!.querySelector('.info-text:not(.leaving) p')?.textContent?.trim()).toBe('Erklärung zu Bildbasierte Gewalt');
    // der Text der Gewaltform blendet dabei aus
    expect(info()!.querySelector('.info-text.leaving')?.textContent?.trim()).toBe('Erklärung zu Bildmissbrauch');
    // zweiter Klick: zurueck zur ganzen Gewaltform und ihrem Text
    subs()[0].click();
    await fixture.whenStable();
    expect(location.search).toBe('?auswahl=bildmissbrauch');
    expect(subs()[0].getAttribute('aria-pressed')).toBe('false');
    expect(text()).toBe('Erklärung zu Bildmissbrauch');

    // andere Untergruppierung: Spalte verschwindet
    radio(el, '.grouping', 'Alter').click();
    fixture.detectChanges();
    expectOne(http, 'GET', '/stories/cloud').flush(points(range(1, 10)));
    await fixture.whenStable();
    expect(info()).toBeNull();
  });

  it('should group by subcategory without extra requests and only show the own subcategories inside a violence type', async () => {
    const { fixture, el } = await render();
    radio(el, '.grouping', 'Unterkategorie').click();
    fixture.detectChanges();
    await fixture.whenStable();
    // steckt schon in den Wolken-Punkten: keine weitere Anfrage
    expect(http.match((r) => r.url.endsWith('/stories/cloud')).length).toBe(0);
    // Reihenfolge wie in /options (nach Oberkategorie), Anteile an allen 31 Geschichten
    expect(labels(el)).toEqual(['Diskriminierung · 3 %', 'Doxxing · 19 %', 'Bildbasierte Gewalt · 81 %']);
    expect(location.search).toBe('?gruppe=unterkategorie');

    // Ebene 2 einer Unterkategorie: Gewaltform ist schon klar und nicht waehlbar
    label(el, 'Doxxing').click();
    await fixture.whenStable();
    expect(el.querySelector('.legend li.active')?.textContent).toContain('Datenmissbrauch');
    const choices = Array.from(el.querySelectorAll('.grouping .segment')).map((l) => l.textContent?.trim());
    expect(choices).not.toContain('Gewaltform');
    expect(choices).not.toContain('Unterkategorie');

    // innerhalb der Gewaltform Datenmissbrauch: nur deren Unterkategorien (Diskriminierung von Geschichte 100 nicht)
    el.querySelector<HTMLButtonElement>('.grouping-bar .filters-reset')!.click();
    await fixture.whenStable();
    label(el, 'Datenmissbrauch').click();
    await fixture.whenStable();
    radio(el, '.grouping', 'Unterkategorie').click();
    fixture.detectChanges();
    await fixture.whenStable();
    expect(labels(el)).toEqual(['Doxxing · 100 %']);
  });

  it('should show a story in every matching platform cluster and say so', async () => {
    const { fixture, el } = await render();
    radio(el, '.grouping', 'Plattform').click();
    fixture.detectChanges();
    const reqs = http.match((r) => r.url.endsWith('/stories/cloud'));
    expect(reqs.map((r) => r.request.params.get('platform_id'))).toEqual(['1', '2', '3', '4']);
    // TikTok und Instagram teilen sich dieselben 6 Geschichten
    reqs.forEach((r, i) => r.flush(i < 2 ? points(range(1, 6)) : i === 2 ? points([7, 8]) : []));
    await fixture.whenStable();
    // jede Plattform einzeln, Anteile an allen 31 Geschichten (Summe ueber 100 % wegen Mehrfachwerten)
    expect(labels(el)).toEqual(['TikTok · 19 %', 'Instagram · 19 %', 'Snapchat · 6 %', 'keine Angabe · 74 %']);
    // zweiter Satz im Hinweis ueber "Gruppieren nach"
    expect(el.querySelector('.toolbar .notice')?.textContent?.replace(/\s+/g, ' ').trim()).toBe(
      'Jeder Punkt ist eine Geschichte. Wähle eine Gruppe, um sie genauer anzusehen. Geschichten können mehreren Gruppen zugeordnet sein.',
    );
  });

  it('should restore grouping and selection from the URL', async () => {
    history.replaceState(null, '', '/?gruppe=alter&auswahl=18-29&gruppe2=gewaltform');
    const { fixture, el } = await render();
    // Werte der Altersgruppen nachladen
    fixture.detectChanges();
    expectOne(http, 'GET', '/stories/cloud').flush(points(range(1, 10)));
    await fixture.whenStable();
    expect(el.querySelector('.crumbs .current')?.textContent).toContain('Alter: 18-29 · 32 %');
    expect(labels(el)).toEqual(['Bildmissbrauch']);
  });

  it('should have no single filters, start with the cloud and reset the view to the start', async () => {
    const { fixture, el } = await render();
    expect(el.querySelector('.filters')).toBeNull();
    // Start ist die Wolke, die Liste gibt es erst nach dem Umschalten
    expect(el.querySelector('app-story-list')).toBeNull();
    // in der Startansicht gibt es nichts zurueckzusetzen
    expect(el.querySelector('.grouping-bar .filters-reset')).toBeNull();

    label(el, 'Datenmissbrauch').click();
    await fixture.whenStable();
    radio(el, '.grouping', 'Alter').click();
    fixture.detectChanges();
    expectOne(http, 'GET', '/stories/cloud').flush(points([100, 200, 201, 202, 203]));
    await fixture.whenStable();
    expect(location.search).toBe('?auswahl=datenmissbrauch&gruppe2=alter');

    el.querySelector<HTMLButtonElement>('.grouping-bar .filters-reset')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.crumbs')).toBeNull();
    expect(labels(el)[0]).toBe('Hatespeech');
    expect(location.search).toBe('');
    expect(el.querySelector('.grouping-bar .filters-reset')).toBeNull();
  });

  it('should open a story from a point and type its full text without a content warning', async () => {
    const { fixture, el } = await render();
    // Punkte werden ins Canvas gezeichnet (in jsdom nicht klickbar): Klick auf einen Punkt nachstellen
    const cloud = fixture.debugElement.query(By.directive(StoryCloud)).componentInstance as unknown as {
      open(s: { id: number; category: string; subcategories: string[]; context: string; example: boolean }): void;
    };
    cloud.open({
      id: 1, category: 'Bildmissbrauch', subcategories: ['Bildbasierte Gewalt'], context: 'geteilt am 01.12.2026',
      example: false,
    });
    expectOne(http, 'GET', '/stories/1').flush({
      id: 1, text: 'Ein persönliches Bild wurde ohne mein Einverständnis weitergegeben.', created_on: '2026-12-01',
      gender: null, age_group: null, perpetrator_relation: null, only_digital: true, ongoing: true,
      time_since: null, frequency: 'täglich', categories: ['Bildmissbrauch'],
      subcategories: [], platforms: ['Instagram'], help: [],
    });
    await fixture.whenStable();
    const popup = () => el.querySelector('.popup')!;
    // oben nur das Datum, kein "Anonym geteilt"
    expect(popup().querySelector('.popup-date')?.textContent?.trim()).toBe('01.12.2026');
    expect(popup().textContent).not.toContain('Anonym');
    // Schlagwoerter: Gewaltform und Unterkategorie, sofort da
    const tags = () => Array.from(popup().querySelectorAll<HTMLButtonElement>('.popup-tag')).map((b) => b.textContent?.trim());
    expect(tags()).toEqual(['Bildmissbrauch', 'Bildbasierte Gewalt']);

    // keine Inhaltswarnung zum Aufdecken: der Text kommt direkt
    expect(popup().querySelector('.reveal')).toBeNull();
    // Screenreader bekommen den ganzen Text, sichtbar erscheint er Buchstabe fuer Buchstabe
    expect(popup().querySelector('.sr-only')?.textContent).toContain('ohne mein Einverständnis');
    expect(popup().querySelector('.popup-text')?.textContent?.length).toBeLessThan(10);
    // Klick in den Text zeigt ihn sofort ganz
    popup().querySelector<HTMLElement>('.popup-text')!.click();
    await fixture.whenStable();
    expect(popup().querySelector('.popup-text')?.textContent).toContain('ohne mein Einverständnis');
    expect(popup().querySelector('.popup-facts')?.textContent).toContain('dauert noch an · täglich · Instagram');

    // Schlagwort Unterkategorie: oeffnet die Gewaltform und hebt die Unterkategorie hervor
    popup().querySelectorAll<HTMLButtonElement>('.popup-tag')[1].click();
    await fixture.whenStable();
    expect(el.querySelector('.popup')).toBeNull();
    expect(el.querySelector('.crumbs .current')?.textContent).toContain('Gewaltform: Bildmissbrauch');
    expect(location.search).toBe('?auswahl=bildmissbrauch&gruppe2=unterkategorie');
    expect(label(el, 'Bildbasierte Gewalt').getAttribute('aria-pressed')).toBe('true');
  });

  describe('list view', () => {
    /** Textanfaenge wie vom Backend: neueste zuerst; Geschichte 1 ist gekuerzt */
    const summaries = () =>
      [...CLOUD].reverse().map((p) => ({
        id: p.id,
        preview: p.id === 1 ? 'Ein persönliches Bild wurde …' : `Geschichte ${p.id}`,
        created_on: p.created_on,
        categories: p.categories,
        subcategories: p.subcategories,
        platforms: [],
      }));
    const switchTo = async (fixture: ComponentFixture<App>, el: HTMLElement, view: 'Wolke' | 'Liste') => {
      Array.from(el.querySelectorAll<HTMLButtonElement>('.view-switch button')).find((b) => b.textContent?.trim() === view)!.click();
      await fixture.whenStable();
    };
    /** Anfrage der Liste (100 je Seite) beantworten */
    const serveList = () => {
      const reqs = http.match((r) => r.url.endsWith('/stories') && r.params.get('limit') === '100');
      expect(reqs.length).toBe(1);
      reqs[0].flush({ items: summaries(), total: CLOUD.length, limit: 100, offset: 0 });
    };
    const sections = (el: HTMLElement) =>
      Array.from(el.querySelectorAll('.list-section')).map((s) => [
        s.querySelector('.list-heading')?.textContent?.trim().replace(/\s+/g, ' ') ?? null,
        s.querySelectorAll('.story').length,
        s.querySelector('.list-more')?.textContent?.trim() ?? null,
      ]);

    it('should show the groups of the cloud as a list and open a group', async () => {
      const { fixture, el } = await render();
      await switchTo(fixture, el, 'Liste');
      expect(location.search).toBe('?ansicht=liste');
      expect(el.querySelector('.stage-wrap')?.classList).toContain('as-list');
      expect(el.querySelector('app-story-list .list-notice')?.textContent).toContain('werden geladen');
      serveList();
      await fixture.whenStable();

      // Uebersicht: je Gewaltform die 3 neuesten, "Alle ansehen" nur wenn es mehr gibt
      expect(sections(el)).toEqual([
        ['Hatespeech 1 Geschichte', 1, null],
        ['Datenmissbrauch 6 Geschichten', 3, 'Alle 6 ansehen →'],
        ['Bildmissbrauch 25 Geschichten', 3, 'Alle 25 ansehen →'],
      ]);
      // Karte: Datum, Schlagwoerter, Textanfang; neueste zuerst
      const first = el.querySelector('.list-section:nth-child(3) .story')!;
      expect(first.querySelector('.story-date')?.textContent?.trim()).toBe('01.12.2026');
      expect(Array.from(first.querySelectorAll('.tag')).map((t) => t.textContent?.trim())).toEqual(['Bildmissbrauch', 'Bildbasierte Gewalt']);
      expect(first.querySelector('.story-text')?.textContent).toBe('Geschichte 25');

      // "Alle ansehen": Gruppe oeffnen wie in der Wolke, mit Erklaerungs-Karte
      el.querySelectorAll<HTMLButtonElement>('.list-more')[1].click();
      await fixture.whenStable();
      expect(location.search).toBe('?auswahl=bildmissbrauch&ansicht=liste');
      expect(el.querySelector('.crumbs .current')?.textContent).toContain('Gewaltform: Bildmissbrauch');
      expect(el.querySelector('.info .info-title')?.textContent?.trim()).toBe('Bildmissbrauch');
      expect(sections(el)).toEqual([[null, 20, 'Mehr laden (5 weitere)']]);
      el.querySelector<HTMLButtonElement>('.list-more')!.click();
      await fixture.whenStable();
      expect(sections(el)).toEqual([[null, 25, null]]);

      // Unterkategorie in der Erklaerungs-Karte: nur deren Geschichten
      el.querySelector<HTMLButtonElement>('.info-sub:not(:disabled)')!.click();
      await fixture.whenStable();
      expect(sections(el)).toEqual([['Bildbasierte Gewalt · 100 % 25 Geschichten', 20, 'Mehr laden (5 weitere)']]);

      // zurueck zur Wolke: Gruppierung und Auswahl bleiben
      await switchTo(fixture, el, 'Wolke');
      expect(location.search).toBe('?auswahl=bildmissbrauch&gruppe2=unterkategorie');
      expect(el.querySelector('app-story-list')).toBeNull();
      expect(el.querySelector('.crumbs .current')?.textContent).toContain('Gewaltform: Bildmissbrauch');
      // die Textanfaenge bleiben geladen: kein neuer Abruf beim naechsten Umschalten
      await switchTo(fixture, el, 'Liste');
      expect(http.match((r) => r.url.endsWith('/stories') && r.params.get('limit') === '100').length).toBe(0);
    });

    it('should open a story from the list as a card and open its tags', async () => {
      const { fixture, el } = await render();
      await switchTo(fixture, el, 'Liste');
      serveList();
      await fixture.whenStable();

      // Geschichte 1: "Weiterlesen" oeffnet die Karte wie ein Punkt in der Wolke, der Text wird nachgeladen
      el.querySelectorAll<HTMLButtonElement>('.list-more')[1].click();
      await fixture.whenStable();
      el.querySelector<HTMLButtonElement>('.list-more')!.click();
      await fixture.whenStable();
      const story = () => Array.from(el.querySelectorAll('.story')).find((s) => s.textContent?.includes('Ein persönliches Bild'))!;
      const read = story().querySelector<HTMLButtonElement>('.story-toggle')!;
      expect(read.textContent?.trim()).toBe('Weiterlesen');
      expect(el.querySelector('.popup')).toBeNull();
      read.focus();
      read.click();
      expectOne(http, 'GET', '/stories/1').flush({
        id: 1, text: 'Ein persönliches Bild wurde ohne mein Einverständnis weitergegeben.', created_on: '2026-12-01',
        gender: null, age_group: null, perpetrator_relation: null, only_digital: true, ongoing: true,
        time_since: null, frequency: 'täglich', categories: ['Bildmissbrauch'],
        subcategories: ['Bildbasierte Gewalt'], platforms: ['Instagram'], help: [],
      });
      await fixture.whenStable();
      const popup = () => el.querySelector('.popup');
      expect(popup()?.querySelector('.popup-date')?.textContent?.trim()).toBe('01.12.2026');
      expect(popup()?.querySelector('.sr-only')?.textContent).toContain('ohne mein Einverständnis');
      expect(popup()?.querySelector('.popup-facts')?.textContent).toContain('dauert noch an · täglich · Instagram');

      // Esc schliesst die Karte, der Fokus steht wieder auf "Weiterlesen"
      escape();
      await popstate();
      await fixture.whenStable();
      expect(popup()).toBeNull();
      expect(document.activeElement).toBe(read);

      // Schlagwort Unterkategorie in der Liste: in der Gewaltform nach Unterkategorie, sie hervorgehoben
      Array.from(story().querySelectorAll<HTMLButtonElement>('.tag')).find((t) => t.textContent?.includes('Bildbasierte Gewalt'))!.click();
      await fixture.whenStable();
      expect(location.search).toBe('?auswahl=bildmissbrauch&gruppe2=unterkategorie&ansicht=liste');
      expect(sections(el)[0][0]).toBe('Bildbasierte Gewalt · 100 % 25 Geschichten');
    });
  });

  it('should show marked examples when the server is not reachable', async () => {
    const fixture = TestBed.createComponent(App);
    fixture.detectChanges();
    expectOne(http, 'GET', '/stories/cloud').error(new ProgressEvent('error'));
    serveDefaults(http);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    expect(el.querySelector('.toolbar .notice')?.textContent).toContain('erfundene Beispiele');
    // Beispiele sind nicht gruppierbar
    expect(el.querySelector('.grouping')).toBeNull();

    // auch als Liste, ohne Anfrage an den Server; als Beispiel gekennzeichnet
    el.querySelectorAll<HTMLButtonElement>('.view-switch button')[1].click();
    await fixture.whenStable();
    expect(el.querySelectorAll('.list-section').length).toBe(7);
    expect(el.querySelector('.story-date')?.textContent?.trim()).toBe('Erfundenes Beispiel');
  });

  it('should walk through the share dialog and submit the story', async () => {
    const { fixture, el } = await render();
    const next = () => el.querySelector<HTMLButtonElement>('.dialog-actions .button:not(.outline)')!;
    const step = async () => {
      next().click();
      await fixture.whenStable();
    };
    const pill = (text: string) =>
      Array.from(el.querySelectorAll<HTMLButtonElement>('.dialog .pill')).find((b) => b.textContent?.trim() === text)!;

    await openDialog(fixture, el);
    expect(el.querySelector('.dialog')?.textContent).toContain('sofort');
    expect(el.querySelector('.dialog')?.textContent).not.toContain('Moderiert');
    expect(next().disabled).toBe(true);

    el.querySelector<HTMLInputElement>('.consent input')!.click();
    await fixture.whenStable();
    await step();
    expect(el.querySelector('.step-title')?.textContent).toBe('Erzählen');
    expect(next().disabled).toBe(true);
    // Schrittleiste: alle Schritte sichtbar, spaetere noch gesperrt
    const stepButtons = () => Array.from(el.querySelectorAll<HTMLButtonElement>('.stepper button'));
    expect(stepButtons().map((b) => b.textContent?.trim())).toEqual(['Erzählen', 'Weitere Fragen', 'Nachlesen & Absenden', 'Hilfsangebote']);
    expect(stepButtons()[1].disabled).toBe(true);
    expect(el.querySelector('.dialog-title')?.textContent).not.toContain('Schritt');

    // Text eingeben, dann pruefen
    const text = 'Seit Wochen schreibt mir Thomas auf Instagram und weiß, wo ich wohne.';
    const area = el.querySelector<HTMLTextAreaElement>('.text-field')!;
    area.value = text;
    area.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    expect(next().textContent).toContain('Text prüfen');
    await step();
    expectOne(http, 'POST', '/stories/check').flush({
      findings: [{ field: 'text', type: 'PERSON', text: 'Thomas', start: 25, end: 31, suggestion: '[PERSON]', auto_masked: false }],
      warnings: [],
      suggested_categories: [{ id: categoryId('Ortung'), name: 'Ortung', parent: 'Cyberstalking', matched_keywords: ['Standort'], rank: 1 }],
      ner_available: true,
    });
    await fixture.whenStable();
    expect(el.querySelector('.step-title')?.textContent).toBe('Prüfen und Anonymisieren');
    expect(el.querySelector('.checked-text mark')?.textContent).toBe('Thomas');
    // mit offenen Funden geht es noch nicht zu den Fragen
    expect(stepButtons()[1].disabled).toBe(true);

    // markierte Stellen ersetzen lassen
    expect(next().textContent).toContain('Markierte Stellen ersetzen');
    await step();
    const anonymize = expectOne(http, 'POST', '/stories/anonymize');
    expect(anonymize.request.body).toEqual({ text, keep: [] });
    const replaced = text.replace('Thomas', '[PERSON]');
    anonymize.flush({ text: replaced, replaced: [], ner_available: true });
    expectOne(http, 'POST', '/stories/check').flush({
      findings: [], warnings: [],
      suggested_categories: [{ id: categoryId('Ortung'), name: 'Ortung', parent: 'Cyberstalking', matched_keywords: ['Standort'], rank: 1 }],
      ner_available: true,
    });
    await fixture.whenStable();
    expect(el.querySelector('.checked-text')?.textContent).toContain('[PERSON]');
    expect(next().textContent).toContain('Weiter');
    expect(stepButtons()[1].disabled).toBe(false);
    await step();
    expect(el.querySelector('.step-title')?.textContent).toBe('Über dich');

    // Ueber dich
    pill('weiblich').click();
    await step();
    expect(el.querySelector('.step-title')?.textContent).toBe('Was passiert ist');

    // Was passiert ist: max. 3 Plattformen
    for (const p of ['TikTok', 'Instagram', 'Snapchat']) pill(p).click();
    await fixture.whenStable();
    expect(pill('WhatsApp').disabled).toBe(true);
    await step();
    expect(el.querySelector('.step-title')?.textContent).toBe('Wann und wie oft');

    // Wann und wie oft: "wie lange her" nur bei Vergangenheit
    pill('Liegt in der Vergangenheit').click();
    await fixture.whenStable();
    pill('<1 Monat').click();
    pill('Dauert noch an').click(); // setzt "wie lange her" zurueck
    await fixture.whenStable();
    expect(pill('<1 Monat')).toBeUndefined();
    await step();
    expect(el.querySelector('.step-title')?.textContent).toBe('Hilfe, die du genutzt hast');

    // genutzte Hilfe
    el.querySelectorAll<HTMLButtonElement>('.help-row')[1].querySelectorAll<HTMLButtonElement>('.pill')[1].click();
    await step();
    expect(el.querySelector('.step-title')?.textContent).toBe('Kategorie');

    // Kategorien: Vorschlag waehlen, Glossar ist da
    const suggestion = () => el.querySelector<HTMLButtonElement>('.pill.suggestion')!;
    // Vorschlag sieht erst nach dem Anwaehlen gewaehlt aus
    expect(suggestion().classList).not.toContain('selected');
    expect(suggestion().getAttribute('aria-pressed')).toBe('false');
    suggestion().click();
    await fixture.whenStable();
    expect(suggestion().classList).toContain('selected');
    const preview = () => el.querySelector('.preview')!.textContent!;
    expect(preview()).toContain('Gehört zu: Cyberstalking');
    expect(preview()).toContain('Erklärung zu Ortung');
    // Haupt- und Unterkategorien sind waehlbar, auch zusammen; Unterkategorien abgesetzt darunter
    expect(pill('Belästigung').classList).toContain('sub');
    expect(pill('Sonstige').classList).not.toContain('sub');
    pill('Cyberstalking').click();
    await fixture.whenStable();
    expect(pill('Cyberstalking').getAttribute('aria-pressed')).toBe('true');
    expect(suggestion().getAttribute('aria-pressed')).toBe('true');
    // Vorschau zeigt das Glossar der zuletzt angewaehlten Kategorie
    expect(preview()).toContain('Erklärung zu Cyberstalking');
    // keine Grenze: noch mehr waehlbar
    for (const name of ['Cybermobbing', 'Beleidigung']) pill(name).click();
    await fixture.whenStable();
    expect(pill('Hatespeech').disabled).toBe(false);
    expect(preview()).toContain('Erklärung zu Beleidigung');
    for (const name of ['Cybermobbing', 'Beleidigung']) pill(name).click(); // wieder abwaehlen
    await fixture.whenStable();
    expect(preview()).toContain('Erklärung zu Cyberstalking');

    // eigene Kategorie, die es schon gibt ("deepfake" -> "Deepfakes"): vorhandene uebernehmen
    const custom = () => el.querySelector<HTMLInputElement>('.custom-category input')!;
    const type = async (value: string) => {
      custom().value = value;
      custom().dispatchEvent(new Event('input'));
      await fixture.whenStable();
    };
    await type('deepfake');
    expect(el.querySelector('.custom-match')?.textContent).toContain('Deepfakes übernehmen');
    expect(el.querySelector('.custom-parent')).toBeNull();
    el.querySelector<HTMLButtonElement>('.custom-match .pill')!.click();
    await fixture.whenStable();
    expect(pill('Deepfakes').getAttribute('aria-pressed')).toBe('true');
    expect(custom().value).toBe('');

    // neue eigene Kategorie: erst waehlen, wohin sie gehoert
    await type('Smart Home');
    expect(el.querySelector('.custom-match')).toBeNull();
    expect(next().disabled).toBe(true);
    const parentPills = () => Array.from(el.querySelectorAll<HTMLButtonElement>('.custom-parent .pill'));
    expect(parentPills().map((b) => b.textContent?.trim())).toContain('+ Neue Hauptkategorie');
    parentPills().find((b) => b.textContent?.trim() === 'Cybermobbing')!.click();
    await fixture.whenStable();
    expect(parentPills().find((b) => b.textContent?.trim() === 'Cybermobbing')!.getAttribute('aria-checked')).toBe('true');
    expect(next().disabled).toBe(false);

    // ueber die Leiste zurueck zu "Weitere Fragen" (beginnt mit "Über dich"): Antwort ist noch da
    stepButtons()[1].click();
    await fixture.whenStable();
    expect(el.querySelector('.step-title')?.textContent).toBe('Über dich');
    expect(pill('weiblich').getAttribute('aria-pressed')).toBe('true');

    // direkt zum letzten Abschnitt springen: neue eigene Kategorie wird vorher geprueft
    // (passiert bei jedem Wechsel zur Uebersicht)
    const answerCustomCheck = async () => {
      const check = expectOne(http, 'POST', '/stories/check');
      expect(check.request.body).toEqual({ custom_category: 'Smart Home' });
      check.flush({ findings: [], warnings: [], suggested_categories: [], ner_available: true });
      await fixture.whenStable();
    };
    stepButtons()[2].click();
    await answerCustomCheck();
    expect(el.querySelector('.step-title')?.textContent).toBe('Nochmal lesen und absenden');
    expect(el.querySelector('.offers')).toBeNull(); // Hilfsangebote erst nach dem Absenden

    // Uebersicht zeigt Text und Antworten
    const summary = () => el.querySelector('.step')!.textContent!;
    expect(summary()).toContain(replaced);
    expect(summary()).toContain('weiblich');
    expect(summary()).toContain('TikTok, Instagram, Snapchat');
    expect(summary()).toContain('Dauert noch an');
    expect(summary()).toContain('Ortung');
    expect(summary()).toContain('Deepfakes');
    expect(summary()).toContain('Smart Home (eigene)');

    // "Ändern" fuehrt zur Frage, "Zur Übersicht" direkt zurueck
    el.querySelector<HTMLButtonElement>('[aria-label="Über dich ändern"]')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.step-title')?.textContent).toBe('Über dich');
    pill('weiblich').click(); // Auswahl aufheben
    await fixture.whenStable();
    const toReview = () =>
      Array.from(el.querySelectorAll<HTMLButtonElement>('.dialog-actions button')).find((b) => b.textContent?.includes('Zur Übersicht'))!;
    toReview().click();
    await answerCustomCheck();
    expect(el.querySelector('.step-title')?.textContent).toBe('Nochmal lesen und absenden');
    expect(summary()).not.toContain('weiblich');

    // Geschichte aendern: Bearbeiten ist sofort offen, zur Uebersicht erst nach erneuter Pruefung
    el.querySelector<HTMLButtonElement>('[aria-label="Geschichte ändern"]')!.click();
    await fixture.whenStable();
    expect(el.querySelector<HTMLTextAreaElement>('.text-field')?.value).toBe(replaced);
    expect(toReview().disabled).toBe(true);
    expect(next().textContent).toContain('Erneut prüfen');
    await step();
    expectOne(http, 'POST', '/stories/check').flush({ findings: [], warnings: [], suggested_categories: [], ner_available: true });
    await fixture.whenStable();
    expect(toReview().disabled).toBe(false);
    toReview().click();
    await answerCustomCheck();
    expect(el.querySelector('.step-title')?.textContent).toBe('Nochmal lesen und absenden');

    // Absenden
    expect(next().textContent).toContain('Absenden');
    await step();
    const create = expectOne(http, 'POST', '/stories');
    expect(create.request.body).toEqual(
      expect.objectContaining({
        text: replaced,
        gender_id: null,
        ongoing: true,
        time_since_id: null,
        category_ids: [categoryId('Ortung'), categoryId('Cyberstalking'), categoryId('Deepfakes')],
        custom_category: 'Smart Home',
        custom_category_parent_id: categoryId('Cybermobbing'),
        help: [{ help_source_id: 6, help_rating_id: 2 }],
        platform_ids: [1, 2, 3],
      }),
    );
    create.flush({ id: 7, text: replaced, masked: false, categories: [], subcategories: [], help_offers: HELP_OFFERS, delete_code: 'K7QX-M2PA-9RTE-HW4C' });
    await fixture.whenStable();
    expect(el.querySelector('.code')?.textContent).toContain('K7QX-M2PA-9RTE-HW4C');
    expect(el.querySelector('.offers')).toBeNull();
    expect(stepButtons().every((b) => b.disabled)).toBe(true); // nach dem Absenden nichts mehr aendern

    // eigene Seite mit den Hilfsangeboten, zurueck zum Code geht noch
    expect(next().textContent).toContain('Weiter zu den Hilfsangeboten');
    await step();
    expect(el.querySelector('.step-title')?.textContent).toBe('Hilfsangebote');
    expect(el.querySelector('.offers')?.textContent).toContain('HateAid');
    expect(el.querySelector('.step .lead')?.textContent).toContain('erleben auch andere Menschen. Du bist nicht allein!');
    // dieselben Karten wie auf der Hilfe-Seite, zugeklappt, der erste Satz ist schon zu sehen
    expect(el.querySelector('.offers .offer-teaser')?.textContent).toContain('Beratung');
    const card = el.querySelector('.offers .offer-toggle') as HTMLButtonElement;
    expect(card.getAttribute('aria-expanded')).toBe('false');
    card.click();
    await fixture.whenStable();
    expect(el.querySelector('.offers .offer-link')?.getAttribute('href')).toBe('https://hateaid.org');
    expect(el.querySelector('[aria-current="step"]')?.textContent?.trim()).toBe('Hilfsangebote');
    Array.from(el.querySelectorAll<HTMLButtonElement>('.dialog-actions button'))
      .find((b) => b.textContent?.includes('Zurück zum Lösch-Code'))!
      .click();
    await fixture.whenStable();
    expect(el.querySelector('.code')?.textContent).toContain('K7QX-M2PA-9RTE-HW4C');
  });

  it('should show a server error in the dialog and keep the text', async () => {
    const { fixture, el } = await render();
    const next = () => el.querySelector<HTMLButtonElement>('.dialog-actions .button:not(.outline)')!;
    await openDialog(fixture, el);
    el.querySelector<HTMLInputElement>('.consent input')!.click();
    await fixture.whenStable();
    next().click();
    await fixture.whenStable();
    const area = el.querySelector<HTMLTextAreaElement>('.text-field')!;
    area.value = 'Eine Geschichte, die lang genug ist.';
    area.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    next().click(); // Text pruefen
    expectOne(http, 'POST', '/stories/check').error(new ProgressEvent('error'));
    await fixture.whenStable();
    expect(el.querySelector('.dialog-error')?.textContent).toContain('Keine Verbindung zum Server');
    expect(el.querySelector('.step-title')?.textContent).toBe('Erzählen');
    expect(el.querySelector<HTMLTextAreaElement>('.text-field')!.value).toBe('Eine Geschichte, die lang genug ist.');
  });

  it('should let the person edit the text on the check page and check it again', async () => {
    const { fixture, el } = await render();
    const next = () => el.querySelector<HTMLButtonElement>('.dialog-actions .button:not(.outline)')!;
    const questions = () => el.querySelectorAll<HTMLButtonElement>('.stepper button')[1];
    await openDialog(fixture, el);
    el.querySelector<HTMLInputElement>('.consent input')!.click();
    await fixture.whenStable();
    next().click();
    await fixture.whenStable();
    const text = 'Seit Wochen schreibt mir Thomas auf Instagram.';
    const area = el.querySelector<HTMLTextAreaElement>('.text-field')!;
    area.value = text;
    area.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    next().click();
    expectOne(http, 'POST', '/stories/check').flush({
      findings: [{ field: 'text', type: 'PERSON', text: 'Thomas', start: 25, end: 31, suggestion: '[PERSON]', auto_masked: false }],
      warnings: [], suggested_categories: [], ner_available: true,
    });
    await fixture.whenStable();

    // auf der Pruefseite selbst aendern
    Array.from(el.querySelectorAll<HTMLButtonElement>('.step .underlined'))
      .find((b) => b.textContent?.includes('Text selbst ändern'))!
      .click();
    await fixture.whenStable();
    expect(el.querySelector('.step-title')?.textContent).toBe('Prüfen und Anonymisieren');
    const edit = el.querySelector<HTMLTextAreaElement>('.text-field')!;
    expect(edit.value).toBe(text);
    edit.value = 'Seit Wochen schreibt mir jemand auf Instagram.';
    edit.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    expect(next().textContent).toContain('Erneut prüfen');
    expect(questions().disabled).toBe(true);

    next().click();
    const check = expectOne(http, 'POST', '/stories/check');
    expect(check.request.body).toEqual({ text: 'Seit Wochen schreibt mir jemand auf Instagram.' });
    check.flush({ findings: [], warnings: [], suggested_categories: [], ner_available: true });
    await fixture.whenStable();
    expect(el.querySelector('.checked-text')?.textContent).toContain('jemand');
    expect(next().textContent).toContain('Weiter');
    expect(questions().disabled).toBe(false);
  });

  it('should delete a story with the delete code after asking once', async () => {
    const { fixture, el } = await render();
    Array.from(el.querySelectorAll<HTMLButtonElement>('.delete .underlined'))
      .find((b) => b.textContent?.includes('Geschichte löschen'))!
      .click();
    await fixture.whenStable();
    const input = el.querySelector<HTMLInputElement>('.delete-form input')!;
    const button = () => el.querySelector<HTMLButtonElement>('.delete-form .button')!;

    input.value = 'aaaa-bbbb-cccc-dddd';
    input.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    button().click();
    await fixture.whenStable();
    expect(el.querySelector('.delete-form')?.textContent).toContain('endgültig');
    button().click();
    expectOne(http, 'POST', '/stories/delete').flush({ detail: 'nicht gefunden' }, { status: 404, statusText: 'Not Found' });
    await fixture.whenStable();
    expect(el.querySelector('.delete-form')?.textContent).toContain('keine Geschichte');

    button().click();
    await fixture.whenStable();
    button().click();
    const req = expectOne(http, 'POST', '/stories/delete');
    expect(req.request.body).toEqual({ delete_code: 'aaaa-bbbb-cccc-dddd' });
    req.flush({ deleted: true });
    await fixture.whenStable();
    expect(el.querySelector('.delete-form')?.textContent).toContain('wurde gelöscht');
  });

  it('should show the code of conduct on top of the share dialog and tick consent', async () => {
    const { fixture, el } = await render();
    const next = () => el.querySelector<HTMLButtonElement>('.dialog-actions .button:not(.outline)')!;

    await openDialog(fixture, el);
    el.querySelector<HTMLButtonElement>('.consent .underlined')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.coc')?.textContent).toContain('Kritische Selbstreflexion');
    expect(el.querySelector('.dialog')).toBeTruthy();

    // Escape schliesst nur den Code of Conduct, das Formular bleibt offen
    document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));
    await fixture.whenStable();
    expect(el.querySelector('.coc')).toBeNull();
    expect(el.querySelector('.dialog')).toBeTruthy();
    expect(next().disabled).toBe(true);

    // "Gelesen" schliesst das Popup und setzt das Haekchen
    el.querySelector<HTMLButtonElement>('.consent .underlined')!.click();
    await fixture.whenStable();
    Array.from(el.querySelectorAll<HTMLButtonElement>('.coc-footer button'))
      .find((b) => b.textContent?.includes('Gelesen'))!
      .click();
    await fixture.whenStable();
    expect(el.querySelector('.coc')).toBeNull();
    expect(el.querySelector('.dialog')).toBeTruthy();
    expect(el.querySelector<HTMLInputElement>('.consent input')!.checked).toBe(true);
    expect(next().disabled).toBe(false);
  });

  it('should open the code of conduct from "Über uns" (no footer anymore)', async () => {
    const { fixture, el } = await render();
    expect(el.querySelector('footer')).toBeNull();
    // Impressum: Link unter dem Code of Conduct, klappt nur den Text auf
    const imprint = Array.from(el.querySelectorAll<HTMLButtonElement>('#code-of-conduct button')).find((b) => b.textContent?.trim() === 'Impressum')!;
    expect(imprint.getAttribute('aria-expanded')).toBe('false');
    expect(el.querySelector<HTMLElement>('#impressum')!.hidden).toBe(true);
    imprint.click();
    await fixture.whenStable();
    expect(imprint.getAttribute('aria-expanded')).toBe('true');
    expect(el.querySelector<HTMLElement>('#impressum')!.hidden).toBe(false);
    expect(el.querySelector('#impressum')?.textContent).toContain('Gruppe von 7 Studierenden');
    imprint.click();
    await fixture.whenStable();
    expect(el.querySelector<HTMLElement>('#impressum')!.hidden).toBe(true);
    Array.from(el.querySelectorAll<HTMLButtonElement>('#about button'))
      .find((b) => b.textContent?.includes('Code of Conduct'))!
      .click();
    await fixture.whenStable();
    expect(el.querySelector('.coc')?.textContent).toContain('Grundsätze für eingereichte Texte');
    expect(el.querySelector('.coc-footer')?.textContent).not.toContain('Gelesen');
    el.querySelector<HTMLButtonElement>('.coc-footer .button')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.coc')).toBeNull();
  });

  it('should show the content warning once per visit and ask for the age group', async () => {
    sessionStorage.clear();
    const { fixture, el } = await render();
    const enter = () => el.querySelector<HTMLButtonElement>('.warning-dialog .button')!;

    expect(el.querySelector('.warning-dialog')?.textContent).toContain('Hier geht es um digitale Gewalt.');
    expect(el.querySelector('main')!.hasAttribute('inert')).toBe(true);
    expect(enter().disabled).toBe(true);

    el.querySelector<HTMLInputElement>('input[value="14-17"]')!.click();
    await fixture.whenStable();
    expect(enter().disabled).toBe(false);

    enter().click();
    await fixture.whenStable();
    expect(el.querySelector('.content-warning')).toBeNull();
    expect(el.querySelector('main')!.hasAttribute('inert')).toBe(false);
    expect(JSON.parse(sessionStorage.getItem('visit')!)).toEqual({ ageGroup: '14-17' });
  });
});
