import { Component, input } from '@angular/core';
import { ParticleBubbles } from '../particle-bubbles/particle-bubbles';
import { scrollToSection } from '../page';

/** 01 Hero: entry section with the particle bubbles */
@Component({
  selector: 'app-hero',
  imports: [ParticleBubbles],
  templateUrl: './hero.html',
  styleUrl: './hero.scss',
})
export class Hero {
  readonly light = input(false);

  /** Number of all shared stories */
  protected readonly total = 250;
  protected readonly scrollToSection = scrollToSection;
}
