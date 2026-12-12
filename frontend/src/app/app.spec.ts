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
    const label = Array.from(el.querySelectorAll<HTMLButtonElement>('.buehne .label')).find((b) =>
      b.textContent?.includes('Doxxing'),
    )!;
    expect(el.querySelectorAll('.buehne .label').length).toBe(7);
    label.click();
    await fixture.whenStable();
    expect(el.querySelector('.aktuell')?.textContent).toContain('Doxxing');

    el.querySelector<HTMLButtonElement>('.zurueck')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.aktuell')).toBeNull();
  });

  it('should open a story from the list view and reveal content warnings', async () => {
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    el.querySelector<HTMLButtonElement>('.ansicht button:last-child')!.click();
    await fixture.whenStable();
    const chip = Array.from(el.querySelectorAll<HTMLButtonElement>('.chip')).find((b) =>
      b.textContent?.includes('Sexualisierte Gewalt'),
    )!;
    chip.click();
    await fixture.whenStable();
    expect(el.querySelectorAll('.liste-wrap .liste li').length).toBe(20);

    el.querySelector<HTMLButtonElement>('.liste-wrap .liste button')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.popup')?.textContent).toContain('Sexualisierte Gewalt');
    el.querySelector<HTMLButtonElement>('.popup .aufdecken')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.popup-text')?.textContent).toContain('Ein persönliches Bild');

    el.querySelector<HTMLButtonElement>('.popup-zu')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.popup')).toBeNull();
  });

  it('should walk through the share dialog', async () => {
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    const weiter = () => el.querySelector<HTMLButtonElement>('.dialog-aktionen .button')!;

    el.querySelector<HTMLButtonElement>('.teilen .button')!.click();
    await fixture.whenStable();
    expect(el.querySelector('.dialog')).toBeTruthy();
    expect(weiter().disabled).toBe(true);

    const checkbox = el.querySelector<HTMLInputElement>('.zustimmung input')!;
    checkbox.click();
    await fixture.whenStable();
    expect(weiter().disabled).toBe(false);

    weiter().click();
    await fixture.whenStable();
    expect(el.textContent).toContain('Schritt 2 von 5');
    expect(weiter().disabled).toBe(true);

    el.querySelector<HTMLButtonElement>('.schritt .unterstrichen')!.click();
    await fixture.whenStable();
    expect(weiter().disabled).toBe(false);

    for (const n of [3, 4, 5]) {
      weiter().click();
      await fixture.whenStable();
      expect(el.textContent).toContain(`Schritt ${n} von 5`);
    }
    expect(weiter().textContent).toContain('Absenden');
    weiter().click();
    await fixture.whenStable();
    expect(el.textContent).toContain('Dieser Prototyp nimmt keine Beiträge entgegen. Deine Angaben');
  });
});
