import { Component, input, output } from '@angular/core';
import { EXIT_URL, scrollToSection } from '../page';

/** Sticky header with navigation, "Verlassen" (leave) link and light/dark toggle */
@Component({
  selector: 'app-header',
  templateUrl: './header.html',
  styleUrl: './header.scss',
})
export class Header {
  readonly light = input(false);
  readonly toggleMode = output<void>();

  protected readonly exitUrl = EXIT_URL;
  protected readonly scrollToSection = scrollToSection;
}
