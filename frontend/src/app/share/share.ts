import { Component, output } from '@angular/core';

/** 03 Share: opens the "Geschichte teilen" (share story) dialog */
@Component({
  selector: 'app-share',
  templateUrl: './share.html',
  styleUrl: './share.scss',
})
export class Share {
  readonly shareStory = output<void>();
}
