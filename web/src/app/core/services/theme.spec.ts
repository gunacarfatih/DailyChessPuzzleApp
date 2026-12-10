import { TestBed } from '@angular/core/testing';
import { Theme } from './theme';

describe('Theme', () => {
  let service: Theme;

  beforeEach(() => {
    localStorage.removeItem('checkrix-theme');
    TestBed.configureTestingModule({});
    service = TestBed.inject(Theme);
  });

  afterEach(() => {
    localStorage.removeItem('checkrix-theme');
    document.documentElement.removeAttribute('data-theme');
  });

  it('should default to dark theme', () => {
    expect(service.mode()).toBe('dark');
  });

  it('should switch to light theme', () => {
    service.setTheme('light');

    expect(service.mode()).toBe('light');
    expect(
      document.documentElement.getAttribute('data-theme')
    ).toBe('light');
  });

  it('should toggle between themes', () => {
    service.toggle();
    expect(service.mode()).toBe('light');

    service.toggle();
    expect(service.mode()).toBe('dark');
  });

  it('should persist the selected theme', () => {
    service.setTheme('light');

    expect(
      localStorage.getItem('checkrix-theme')
    ).toBe('light');
  });

  it('should restore a saved theme', () => {
    TestBed.resetTestingModule();
    localStorage.setItem('checkrix-theme', 'light');

    const restored = TestBed.inject(Theme);

    expect(restored.mode()).toBe('light');
  });
});