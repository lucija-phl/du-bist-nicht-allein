import { Component, input } from '@angular/core';
import { kategorieFarbe } from '../geschichten-daten';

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

/** 04 Hilfe: Notrufnummern und Beratung nach Kategorie */
@Component({
  selector: 'app-hilfe',
  templateUrl: './hilfe.html',
  styleUrl: './hilfe.scss',
})
export class Hilfe {
  readonly hell = input(false);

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

  /** Farbe einer Kategorie laut Farbcode */
  protected farbe(kategorie: string): string {
    return kategorieFarbe(kategorie, this.hell());
  }
}
