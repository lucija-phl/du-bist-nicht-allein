import { Component } from '@angular/core';
import { scrollToSection } from '../page';

/** Footer with legal links and partner logos */
@Component({
  selector: 'app-footer',
  templateUrl: './footer.html',
  styleUrl: './footer.scss',
})
export class Footer {
  protected readonly scrollToSection = scrollToSection;
}
