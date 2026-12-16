import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { PuzzleHub } from './puzzle-hub';
import {
  AuthSessionStore,
} from '../../../core/services/auth-session-store';

describe('PuzzleHub', () => {
  let component: PuzzleHub;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        {
          provide: AuthSessionStore,
          useValue: {
            isAuthenticated: signal(false),
          },
        },
      ],
    });

    component = TestBed.runInInjectionContext(
      () => new PuzzleHub(),
    );
  });

  it('exposes five puzzle modes', () => {
    expect(component.modes).toHaveLength(5);
  });

  it('exposes unique routes', () => {
    const routes = component.modes.map(mode => mode.route);

    expect(new Set(routes).size).toBe(routes.length);
  });

  it('allows guest access to daily puzzles', () => {
    expect(component.modes.find(
      mode => mode.route === '/puzzle/daily',
    )?.requiresAuth).toBe(false);
  });

  it('allows guest access to rush and practice', () => {
    for (const route of ['/rush', '/practice']) {
      expect(component.modes.find(
        mode => mode.route === route,
      )?.requiresAuth).toBe(false);
    }
  });

  it('requires authentication for bonus and battle', () => {
    for (const route of ['/puzzle/bonus', '/battle']) {
      expect(component.modes.find(
        mode => mode.route === route,
      )?.requiresAuth).toBe(true);
    }
  });
});
