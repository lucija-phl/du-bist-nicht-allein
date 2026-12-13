import { Component, input } from '@angular/core';
import { StoryCloud } from '../story-cloud/story-cloud';

/** 02 Geschichten: die Geschichtenwolke */
@Component({
  selector: 'app-stories',
  imports: [StoryCloud],
  templateUrl: './stories.html',
  styleUrl: './stories.scss',
})
export class Stories {
  readonly light = input(false);
}
