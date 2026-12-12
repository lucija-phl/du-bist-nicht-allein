import { TestBed } from '@angular/core/testing';
import { App } from './app';

describe('App', () => {
  beforeEach(async () => {
    // most tests start on the page itself, as if the content warning was already confirmed
    sessionStorage.setItem('visit', JSON.stringify({ ageGroup: 'no-answer' }));
    await TestBed.configureTestingModule({
      imports: [App],
    }).compileComponents();
  });

  it('should create the app', () => {
    const fixture = TestBed.createComponent(App);
    const app = fixture.componentInstance;
    expect(app).toBeTruthy();
  });

  it('should render headline', async () => {
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const compiled = fixture.nativeElement as HTMLElement;
    expect(compiled.querySelector('h1')?.textContent).toContain('Digitale Gewalt');
  });

  it('should filter the story cloud by category and return to all', async () => {
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    const label = Array.from(el.querySelectorAll<HTMLButtonElement>('.stage .label')).find((b) =>
      b.textContent?.includes('Doxxing'),
    )!;
    expect(el.querySelectorAll('.stage .label').length).toBe(7);
    label.click();
    await fixture.whenStable();
    expect(el.querySelector('.current')?.textContent).toContain('Doxxing');

    el.querySelector<HTMLButtonElement>('.back')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.current')).toBeNull();
  });

  it('should open a story from the list view and reveal content warnings', async () => {
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    el.querySelector<HTMLButtonElement>('.view-toggle button:last-child')!.click();
    await fixture.whenStable();
    const chip = Array.from(el.querySelectorAll<HTMLButtonElement>('.chip')).find((b) =>
      b.textContent?.includes('Sexualisierte Gewalt'),
    )!;
    chip.click();
    await fixture.whenStable();
    expect(el.querySelectorAll('.list-wrap .list li').length).toBe(20);

    el.querySelector<HTMLButtonElement>('.list-wrap .list button')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.popup')?.textContent).toContain('Sexualisierte Gewalt');
    el.querySelector<HTMLButtonElement>('.popup .reveal')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.popup-text')?.textContent).toContain('Ein persönliches Bild');

    el.querySelector<HTMLButtonElement>('.popup-close')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.popup')).toBeNull();
  });

  it('should walk through the share dialog', async () => {
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    const next = () => el.querySelector<HTMLButtonElement>('.dialog-actions .button')!;

    el.querySelector<HTMLButtonElement>('.share .button')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.dialog')).toBeTruthy();
    expect(next().disabled).toBe(true);

    const checkbox = el.querySelector<HTMLInputElement>('.consent input')!;
    checkbox.click();
    await fixture.whenStable();
    expect(next().disabled).toBe(false);

    next().click();
    await fixture.whenStable();
    expect(el.textContent).toContain('Schritt 2 von 5');
    expect(next().disabled).toBe(true);

    el.querySelector<HTMLButtonElement>('.step .underlined')!.click();
    await fixture.whenStable();
    expect(next().disabled).toBe(false);

    for (const n of [3, 4, 5]) {
      next().click();
      await fixture.whenStable();
      expect(el.textContent).toContain(`Schritt ${n} von 5`);
    }
    expect(next().textContent).toContain('Absenden');
    next().click();
    await fixture.whenStable();
    expect(el.textContent).toContain('Dieser Prototyp nimmt keine Beiträge entgegen. Deine Angaben');
  });

  it('should show the code of conduct on top of the share dialog and tick consent', async () => {
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    const next = () => el.querySelector<HTMLButtonElement>('.dialog-actions .button')!;

    el.querySelector<HTMLButtonElement>('.share .button')!.click();
    await fixture.whenStable();
    el.querySelector<HTMLButtonElement>('.consent .underlined')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.coc')?.textContent).toContain('Kritische Selbstreflexion');
    expect(el.querySelector('.dialog')).toBeTruthy();

    // Escape closes only the code of conduct, the form stays open
    document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));
    await fixture.whenStable();
    expect(el.querySelector('.coc')).toBeNull();
    expect(el.querySelector('.dialog')).toBeTruthy();
    expect(next().disabled).toBe(true);

    // "Gelesen" closes the popup and ticks the checkbox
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
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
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
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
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
