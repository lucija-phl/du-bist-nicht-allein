import { TestBed } from '@angular/core/testing';
import { App } from './app';

describe('App', () => {
  beforeEach(async () => {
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
});
