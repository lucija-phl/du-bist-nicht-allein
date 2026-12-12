import { Component, output } from '@angular/core';

/** 06 About us, with code of conduct and privacy */
@Component({
  selector: 'app-about',
  templateUrl: './about.html',
  styleUrl: './about.scss',
})
export class About {
  /** Asks the page to show the code of conduct popup */
  readonly showCodeOfConduct = output<void>();
}
