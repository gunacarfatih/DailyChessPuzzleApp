import { signal } from '@angular/core';
import { PracticeDashboard } from './practice-dashboard';

describe('PracticeDashboard configuration', () => {
  function create() {
    return {
      configurationLocked: signal(false),
      availableThemes: signal([
        'fork', 'pin', 'skewer',
        ...Array.from(
          { length: 12 },
          (_, index) => `theme-${index}`,
        ),
      ]),
      selectedThemes: signal<string[]>([]),
      maximumThemes: 10,
      message: signal(''),
    };
  }

  function toggle(
    context: ReturnType<typeof create>,
    theme: string,
  ) {
    PracticeDashboard.prototype.toggleTheme.call(
      context as unknown as PracticeDashboard,
      theme,
    );
  }

  it('selects an available theme', () => {
    const context = create();

    toggle(context, 'fork');

    expect(context.selectedThemes()).toEqual(['fork']);
  });

  it('removes an already selected theme', () => {
    const context = create();

    toggle(context, 'fork');
    toggle(context, 'fork');

    expect(context.selectedThemes()).toEqual([]);
  });

  it('rejects unavailable themes', () => {
    const context = create();

    toggle(context, 'unknown-theme');

    expect(context.selectedThemes()).toEqual([]);
  });

  it('prevents selection while configuration is locked', () => {
    const context = create();
    context.configurationLocked.set(true);

    toggle(context, 'fork');

    expect(context.selectedThemes()).toEqual([]);
  });

  it('allows ten selected themes', () => {
    const context = create();

    for (let index = 0; index < 10; index++) {
      toggle(context, `theme-${index}`);
    }

    expect(context.selectedThemes()).toHaveLength(10);
  });

  it('rejects an eleventh theme', () => {
    const context = create();

    for (let index = 0; index < 11; index++) {
      toggle(context, `theme-${index}`);
    }

    expect(context.selectedThemes()).toHaveLength(10);
    expect(context.message()).toBe('webPracticeThemeLimit');
  });

  it('allows removal after reaching the limit', () => {
    const context = create();

    for (let index = 0; index < 10; index++) {
      toggle(context, `theme-${index}`);
    }

    toggle(context, 'theme-0');

    expect(context.selectedThemes()).toHaveLength(9);
  });

  it('clears the limit message after removal', () => {
    const context = create();

    for (let index = 0; index < 11; index++) {
      toggle(context, `theme-${index}`);
    }

    toggle(context, 'theme-0');

    expect(context.message()).toBe('');
  });

  it('clears selected themes', () => {
    const context = create();

    toggle(context, 'fork');
    toggle(context, 'pin');

    PracticeDashboard.prototype.clearThemes.call(
      context as unknown as PracticeDashboard,
    );

    expect(context.selectedThemes()).toEqual([]);
  });

  it('preserves selected themes while locked', () => {
    const context = create();

    toggle(context, 'fork');
    context.configurationLocked.set(true);

    PracticeDashboard.prototype.clearThemes.call(
      context as unknown as PracticeDashboard,
    );

    expect(context.selectedThemes()).toEqual(['fork']);
  });
});
