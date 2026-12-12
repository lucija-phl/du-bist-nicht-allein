import { Component, input } from '@angular/core';
import { categoryColor } from '../story-data';

interface HelpOffer {
  name: string;
  url: string;
}

const HATEAID: HelpOffer = { name: 'HateAid', url: 'https://hateaid.org/betroffenenberatung/' };
const COMPLAINTS_OFFICE: HelpOffer = { name: 'Internet-Beschwerdestelle', url: 'https://www.internet-beschwerdestelle.de/' };
const JUUUPORT: HelpOffer = { name: 'JUUUPORT', url: 'https://www.juuuport.de/beratung' };
const STOPNCII: HelpOffer = { name: 'StopNCII', url: 'https://stopncii.org/' };
const AKTIV: HelpOffer = { name: 'Aktiv gegen digitale Gewalt', url: 'https://www.aktiv-gegen-digitale-gewalt.de/' };
const JUGENDSCHUTZ: HelpOffer = { name: 'jugendschutz.net', url: 'https://www.jugendschutz.net/' };

/** 04 Help: emergency numbers and counseling by category */
@Component({
  selector: 'app-help',
  templateUrl: './help.html',
  styleUrl: './help.scss',
})
export class Help {
  readonly light = input(false);

  protected readonly hotlines = [
    { name: 'Notruf', number: '110', tel: '110' },
    { name: 'Hilfetelefon Gewalt gegen Frauen', number: '116 016', tel: '116016' },
    { name: 'Nummer gegen Kummer', number: '116 111', tel: '116111' },
    { name: 'Weisser Ring', number: '116 006', tel: '116006' },
  ];

  protected readonly counseling: { category: string; offers: HelpOffer[] }[] = [
    { category: 'Deep Fakes', offers: [HATEAID, STOPNCII] },
    { category: 'Sexualisierte Gewalt', offers: [STOPNCII, JUGENDSCHUTZ, HATEAID] },
    { category: 'Cyber-Mobbing', offers: [JUUUPORT, HATEAID] },
    { category: 'Hatespeech', offers: [HATEAID, COMPLAINTS_OFFICE] },
    { category: 'Cyber Stalking', offers: [AKTIV, HATEAID] },
    { category: 'Doxxing', offers: [HATEAID, COMPLAINTS_OFFICE] },
    { category: 'Sonstiges', offers: [AKTIV, JUUUPORT] },
  ];

  /** Color of a category according to the color code */
  protected color(category: string): string {
    return categoryColor(category, this.light());
  }
}
