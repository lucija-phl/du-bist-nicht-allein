import { Component, output } from '@angular/core';
import { scrollToSection } from '../page';

/** Footer mit rechtlichen Links und Partner-Logos */
@Component({
  selector: 'app-footer',
  templateUrl: './footer.html',
  styleUrl: './footer.scss',
})
export class Footer {
  /** Bittet die Seite, das Popup mit dem Code of Conduct zu zeigen */
  readonly showCodeOfConduct = output<void>();

  protected readonly scrollToSection = scrollToSection;
}
