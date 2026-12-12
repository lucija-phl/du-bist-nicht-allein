import { Component, input } from '@angular/core';
import { StoryCloud } from '../story-cloud/story-cloud';

/** 02 Stories: the story cloud */
@Component({
  selector: 'app-stories',
  imports: [StoryCloud],
  templateUrl: './stories.html',
  styleUrl: './stories.scss',
})
export class Stories {
  readonly light = input(false);
}
