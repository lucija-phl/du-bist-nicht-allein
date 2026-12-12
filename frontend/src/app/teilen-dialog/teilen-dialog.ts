import { Component, computed, input, signal } from '@angular/core';
import { WOLKEN_KATEGORIEN, kategorieFarbe } from '../geschichten-daten';
import { AUSSTIEG_URL, scrollenZu } from '../seite';

/** Dialog „Geschichte teilen“ in fünf Schritten */
@Component({
  selector: 'app-teilen-dialog',
  templateUrl: './teilen-dialog.html',
  styleUrl: './teilen-dialog.scss',
  host: { '(document:keydown.escape)': 'onEscape()' },
})
export class TeilenDialog {
  readonly hell = input(false);

  protected readonly ausstiegUrl = AUSSTIEG_URL;
  protected readonly scrollenZu = scrollenZu;

  /** Kategorien für den Dialog (gemeinsame Daten mit der Geschichten-Wolke) */
  protected readonly kategorien = WOLKEN_KATEGORIEN;

  protected readonly dialogOffen = signal(false);
  protected readonly schritt = signal(1);
  protected readonly schritte = 5;
  protected readonly zustimmung = signal(false);
  protected readonly erzaehlung = signal('');
  protected readonly maxZeichen = 2000;
  protected readonly gewaehlteKategorien = signal<ReadonlySet<string>>(new Set());
  protected readonly vorschlaege = ['Cyber Stalking', 'Doxxing'];
  protected readonly kontextFragen = [
    { frage: 'Plattform', optionen: ['Social Media', 'Messenger', 'Gaming', 'Dating-Apps', 'E-Mail', 'Foren', 'Anderes'] },
    { frage: 'Wann', optionen: ['In den letzten 4 Wochen', 'In diesem Jahr', 'Länger her'] },
    { frage: 'Dauert es noch an?', optionen: ['Ja', 'Nein', 'Weiß nicht'] },
  ];
  protected readonly kontext = signal<Record<string, string>>({});
  protected readonly standortGeschwaerzt = signal(false);
  protected readonly eingereicht = signal(false);

  protected readonly ersteKategorie = computed(() => {
    const [erste] = this.gewaehlteKategorien();
    return erste ? this.kategorien.find((k) => k.name === erste) : undefined;
  });

  /** Öffnet den Dialog bei Schritt 1 (wird vom Abschnitt „Teilen“ aufgerufen) */
  oeffnen(): void {
    this.schritt.set(1);
    this.eingereicht.set(false);
    this.dialogOffen.set(true);
  }

  /** Farbe einer Kategorie laut Farbcode */
  protected farbe(kategorie: string): string {
    return kategorieFarbe(kategorie, this.hell());
  }

  protected dialogSchliessen(): void {
    this.dialogOffen.set(false);
  }

  protected weiter(): void {
    if (this.schritt() < this.schritte) {
      this.schritt.update((s) => s + 1);
    } else {
      this.eingereicht.set(true);
    }
  }

  protected zurueck(): void {
    this.schritt.update((s) => Math.max(1, s - 1));
  }

  protected kannWeiter(): boolean {
    switch (this.schritt()) {
      case 1:
        return this.zustimmung();
      case 2:
        return this.erzaehlung().trim().length > 0;
      default:
        return true;
    }
  }

  protected beispielEinsetzen(): void {
    this.erzaehlung.set(
      'Seit ich meinen Standort in einer App geteilt habe, werde ich von einer früheren Bekanntschaft verfolgt. Die Nachrichten erreichen mich noch immer.',
    );
  }

  protected kategorieUmschalten(name: string): void {
    this.gewaehlteKategorien.update((set) => {
      const neu = new Set(set);
      if (neu.has(name)) {
        neu.delete(name);
      } else {
        neu.add(name);
      }
      return neu;
    });
  }

  protected kontextWaehlen(frage: string, option: string): void {
    this.kontext.update((k) => ({ ...k, [frage]: k[frage] === option ? '' : option }));
  }

  protected onEscape(): void {
    if (this.dialogOffen()) {
      this.dialogSchliessen();
    }
  }
}
