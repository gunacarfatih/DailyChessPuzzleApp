import { routes } from './app.routes';
import { authGuard } from './core/guards/auth-guard';
import { safeReturnUrl } from './core/utils/safe-return-url';

describe('New feature routing contracts', () => {
  const children = routes[0].children ?? [];

  for (const path of [
    'rush',
    'practice',
    'battle',
    'friends',
    'messages',
    'more',
    'puzzle',
  ]) {
    it(`registers lazy route ${path}`, () => {
      const route = children.find(item => item.path === path);

      expect(route).toBeDefined();
      expect(typeof route?.loadComponent).toBe('function');
    });
  }

  for (const path of ['battle', 'friends', 'messages']) {
    it(`protects authenticated route ${path}`, () => {
      const route = children.find(item => item.path === path);

      expect(route?.canActivate).toContain(authGuard);
    });
  }

  for (const path of ['rush', 'practice', 'more', 'puzzle']) {
    it(`allows public route ${path}`, () => {
      const route = children.find(item => item.path === path);

      expect(route?.canActivate ?? []).not.toContain(authGuard);
    });
  }

  for (const path of [
    '/rush',
    '/practice',
    '/battle',
    '/friends',
    '/messages',
    '/more',
  ]) {
    it(`preserves safe return route ${path}`, () => {
      expect(safeReturnUrl(path)).toBe(path);
    });
  }
});
