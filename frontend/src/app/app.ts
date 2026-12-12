import { Component, ElementRef, computed, signal } from '@angular/core';
import { PartikelBubbles } from './partikel-bubbles/partikel-bubbles';
import { GeschichtenWolke } from './geschichten-wolke/geschichten-wolke';
import { WOLKEN_KATEGORIEN, kategorieFarbe } from './geschichten-daten';




interface HilfeAngebot {
  name: string;
  url: string;
}

const HATEAID: HilfeAngebot = { name: 'HateAid', url: 'https://hateaid.org/betroffenenberatung/' };
const BESCHWERDESTELLE: HilfeAngebot = { name: 'Internet-Beschwerdestelle', url: 'https://www.internet-beschwerdestelle.de/' };
const JUUUPORT: HilfeAngebot = { name: 'JUUUPORT', url: 'https://www.juuuport.de/beratung' };
const STOPNCII: HilfeAngebot = { name: 'StopNCII', url: 'https://stopncii.org/' };
const AKTIV: HilfeAngebot = { name: 'Aktiv gegen digitale Gewalt', url: 'https://www.aktiv-gegen-digitale-gewalt.de/' };
const JUGENDSCHUTZ: HilfeAngebot = { name: 'jugendschutz.net', url: 'https://www.jugendschutz.net/' };

const AUSSTIEG_URL = 'https://www.google.de';

@Component({
  selector: 'app-root',
  imports: [PartikelBubbles, GeschichtenWolke],
  templateUrl: './app.html',
  styleUrl: './app.scss',
  host: { '(document:keydown.escape)': 'onEscape()' },
})
export class App {
  protected readonly ausstiegUrl = AUSSTIEG_URL;

  /** Kategorien für den Dialog (gemeinsame Daten mit der Geschichten-Wolke) */
  protected readonly kategorien = WOLKEN_KATEGORIEN;




  protected readonly notrufe = [
    { name: 'Notruf', nummer: '110', tel: '110' },
    { name: 'Hilfetelefon Gewalt gegen Frauen', nummer: '116 016', tel: '116016' },
    { name: 'Nummer gegen Kummer', nummer: '116 111', tel: '116111' },
    { name: 'Weisser Ring', nummer: '116 006', tel: '116006' },
  ];

  protected readonly beratung: { kategorie: string; angebote: HilfeAngebot[] }[] = [
    { kategorie: 'Deep Fakes', angebote: [HATEAID, STOPNCII] },
    { kategorie: 'Sexualisierte Gewalt', angebote: [STOPNCII, JUGENDSCHUTZ, HATEAID] },
    { kategorie: 'Cyber-Mobbing', angebote: [JUUUPORT, HATEAID] },
    { kategorie: 'Hatespeech', angebote: [HATEAID, BESCHWERDESTELLE] },
    { kategorie: 'Cyber Stalking', angebote: [AKTIV, HATEAID] },
    { kategorie: 'Doxxing', angebote: [HATEAID, BESCHWERDESTELLE] },
    { kategorie: 'Sonstiges', angebote: [AKTIV, JUUUPORT] },
  ];


  // Seitenzustand
  protected readonly hell = signal(false);
  /** Anzahl aller geteilten Geschichten */
  protected readonly gesamt = 250;

  // Dialog „Geschichte teilen“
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

  constructor(private readonly host: ElementRef<HTMLElement>) {}

  protected modusWechseln(): void {
    this.hell.update((h) => !h);
    document.documentElement.classList.toggle('hell', this.hell());
  }

  protected scrollenZu(id: string): void {
    this.host.nativeElement.querySelector(`#${id}`)?.scrollIntoView({ behavior: 'smooth' });
  }

  /** Farbe einer Kategorie laut Farbcode */
  protected farbe(kategorie: string): string {
    return kategorieFarbe(kategorie, this.hell());
  }

  // Dialog
  protected dialogOeffnen(): void {
    this.schritt.set(1);
    this.eingereicht.set(false);
    this.dialogOffen.set(true);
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
