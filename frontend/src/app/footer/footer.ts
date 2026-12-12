import { Component, output } from '@angular/core';
import { scrollToSection } from '../page';

/** Footer with legal links and partner logos */
@Component({
  selector: 'app-footer',
  templateUrl: './footer.html',
  styleUrl: './footer.scss',
})
export class Footer {
  /** Asks the page to show the code of conduct popup */
  readonly showCodeOfConduct = output<void>();

  protected readonly scrollToSection = scrollToSection;
}
