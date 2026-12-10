import { TranslocoPipe } from '@jsverse/transloco';
import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';
import { Verification } from '../verification/verification';

@Component({
  selector: 'app-password-reset',
  imports: [TranslocoPipe, Verification, RouterLink],
  template: `
    <section class="auth-page">
      <article class="auth-card card">
        <app-verification mode="password" />
        <a routerLink="/login">{{ 'webBackToLogin' | transloco }}</a>
      </article>
    </section>
  `,
  styleUrl: '../login/login.scss',
})
export class PasswordReset {}