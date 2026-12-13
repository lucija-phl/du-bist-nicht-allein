import { TestBed, ComponentFixture } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, TestRequest, provideHttpClientTesting } from '@angular/common/http/testing';
import { App } from './app';
import { CloudPoint, Options } from './api';
import { quickExit } from './page';

// ---------- Testdaten (so wie das Backend antwortet) ----------

const MAIN_CATEGORIES = [
  'Cybermobbing', 'Hatespeech', 'Cyberstalking', 'Datenmissbrauch', 'Bildmissbrauch', 'Sexualisierte Gewalt', 'Sonstige',
];
const SUBCATEGORIES: Record<string, string[]> = {
  Cybermobbing: ['Beleidigung', 'Ausgrenzung'],
  Cyberstalking: ['Ortung', 'Belästigung'],
  Bildmissbrauch: ['Bildbasierte Gewalt', 'Deepfakes'],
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
    categories: ['Bildbasierte sexualisierte Gewalt'],
    subcategories: [],
  })),
  {
    id: 100,
    created_on: '2026-11-02',
    categories: ['Doxxing & Identitätsmissbrauch', 'Hassrede & Bedrohung'],
    subcategories: [],
  },
];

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

  it('should filter the story cloud by category and return to all', async () => {
    const { fixture, el } = await render();
    expect(el.querySelectorAll('.stage .label').length).toBe(8);
    const label = Array.from(el.querySelectorAll<HTMLButtonElement>('.stage .label')).find((b) =>
      b.textContent?.includes('Doxxing'),
    )!;
    label.click();
    await fixture.whenStable();
    expect(el.querySelector('.current')?.textContent).toContain('Doxxing & Identitätsmissbrauch');

    el.querySelector<HTMLButtonElement>('.back')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.current')).toBeNull();
  });

  it('should open a story from the list view, load the full text and reveal content warnings', async () => {
    const { fixture, el } = await render();
    el.querySelector<HTMLButtonElement>('.view-toggle button:last-child')!.click();
    await fixture.whenStable();
    // ohne Filter jede Geschichte nur einmal (26), obwohl Geschichte 100 in zwei Wolken liegt
    expect(el.querySelectorAll('.list-wrap .list li').length).toBe(20);
    const chip = Array.from(el.querySelectorAll<HTMLButtonElement>('.chip')).find((b) =>
      b.textContent?.includes('Bildbasierte sexualisierte Gewalt'),
    )!;
    chip.click();
    await fixture.whenStable();
    expect(el.querySelectorAll('.list-wrap .list li').length).toBe(20);

    el.querySelector<HTMLButtonElement>('.list-wrap .list button')!.click();
    expectOne(http, 'GET', '/stories/1').flush({
      id: 1, text: 'Ein persönliches Bild wurde ohne mein Einverständnis weitergegeben.', created_on: '2026-12-01',
      gender: null, age_group: null, perpetrator_relation: null, only_digital: true, ongoing: true,
      time_since: null, frequency: 'täglich', categories: ['Bildbasierte sexualisierte Gewalt'],
      subcategories: [], platforms: ['Instagram'], help: [],
    });
    await fixture.whenStable();
    expect(el.querySelector('.popup')?.textContent).toContain('Bildbasierte sexualisierte Gewalt');
    el.querySelector<HTMLButtonElement>('.popup .reveal')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.popup-text')?.textContent).toContain('ohne mein Einverständnis');
    expect(el.querySelector('.popup-facts')?.textContent).toContain('dauert noch an · täglich · Instagram');
    expect(el.querySelector('.popup-footer')?.textContent).toContain('Anonym geteilt am 01.12.2026');

    el.querySelector<HTMLButtonElement>('.popup-close')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.popup')).toBeNull();
  });

  it('should show marked examples when the server is not reachable', async () => {
    const fixture = TestBed.createComponent(App);
    fixture.detectChanges();
    expectOne(http, 'GET', '/stories/cloud').error(new ProgressEvent('error'));
    serveDefaults(http);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    expect(el.querySelector('.toolbar .notice')?.textContent).toContain('erfundene Beispiele');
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
    expect(el.querySelector('.preview')?.textContent).toContain('Bubble: Cyberstalking');
    expect(el.querySelector('.preview')?.textContent).toContain('Erklärung zu Ortung');
    // Haupt- und Unterkategorien sind waehlbar, auch zusammen; Unterkategorien abgesetzt darunter
    expect(pill('Belästigung').classList).toContain('sub');
    expect(pill('Sonstige').classList).not.toContain('sub');
    pill('Cyberstalking').click();
    await fixture.whenStable();
    expect(pill('Cyberstalking').getAttribute('aria-pressed')).toBe('true');
    expect(suggestion().getAttribute('aria-pressed')).toBe('true');

    // ueber die Leiste zurueck zu "Weitere Fragen" (beginnt mit "Über dich"): Antwort ist noch da
    stepButtons()[1].click();
    await fixture.whenStable();
    expect(el.querySelector('.step-title')?.textContent).toBe('Über dich');
    expect(pill('weiblich').getAttribute('aria-pressed')).toBe('true');

    // direkt zum letzten Abschnitt springen
    stepButtons()[2].click();
    await fixture.whenStable();
    expect(el.querySelector('.step-title')?.textContent).toBe('Nochmal lesen und absenden');
    expect(el.querySelector('.offers')).toBeNull(); // Hilfsangebote erst nach dem Absenden

    // Uebersicht zeigt Text und Antworten
    const summary = () => el.querySelector('.step')!.textContent!;
    expect(summary()).toContain(replaced);
    expect(summary()).toContain('weiblich');
    expect(summary()).toContain('TikTok, Instagram, Snapchat');
    expect(summary()).toContain('Dauert noch an');
    expect(summary()).toContain('Ortung');

    // "Ändern" fuehrt zur Frage, "Zur Übersicht" direkt zurueck
    el.querySelector<HTMLButtonElement>('[aria-label="Über dich ändern"]')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.step-title')?.textContent).toBe('Über dich');
    pill('weiblich').click(); // Auswahl aufheben
    await fixture.whenStable();
    const toReview = () =>
      Array.from(el.querySelectorAll<HTMLButtonElement>('.dialog-actions button')).find((b) => b.textContent?.includes('Zur Übersicht'))!;
    toReview().click();
    await fixture.whenStable();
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
    await fixture.whenStable();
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
        category_ids: [categoryId('Ortung'), categoryId('Cyberstalking')],
        custom_category: null,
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

  it('should open the code of conduct from the footer', async () => {
    const { fixture, el } = await render();
    Array.from(el.querySelectorAll<HTMLButtonElement>('.footer-links button'))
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
