import { LanguageSelector } from '../language-selector/language-selector';
import { TranslocoPipe } from '@jsverse/transloco';
import { Component, inject } from '@angular/core';
import { RouterLink } from '@angular/router';

import { Theme } from '../../../core/services/theme';
import {
  AuthSessionStore,
} from '../../../core/services/auth-session-store';

@Component({
  selector: 'app-header',
  imports: [RouterLink, TranslocoPipe, LanguageSelector],
  templateUrl: './header.html',
  styleUrl: './header.scss',
})
export class Header {
  protected readonly theme = inject(Theme);
  protected readonly session = inject(AuthSessionStore);
}