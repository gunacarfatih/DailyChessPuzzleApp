import { getTranslocoTestingModule } from '../../core/i18n/transloco-testing';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';
import { Settings } from './settings';

describe('Settings', () => {
  let component: Settings;
  let fixture: ComponentFixture<Settings>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Settings],
      providers: [
        provideRouter([]),
        provideHttpClient(),
        provideHttpClientTesting(),
      ],
    }).compileComponents();

    fixture = TestBed.createComponent(Settings);
    component = fixture.componentInstance;
    await fixture.whenStable();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });

  it('opens account management by default', () => {
    expect(component.sections().account).toBe(true);
  });

  it('keeps appearance collapsed by default', () => {
    expect(component.sections().appearance).toBe(false);
  });

  it('keeps security collapsed by default', () => {
    expect(component.sections().security).toBe(false);
  });

  it('toggles appearance section', () => {
    component.toggleSection('appearance');
    expect(component.sections().appearance).toBe(true);
  });

  it('does not open account forms for guests', () => {
    component.openForm('delete');
    expect(component.activeForm()).toBeNull();
  });

  it('keeps account management collapsible', () => {
    component.toggleSection('account');
    expect(component.sections().account).toBe(false);

    component.toggleSection('account');
    expect(component.sections().account).toBe(true);
  });

  it('clears sensitive fields when closing form', () => {
    component.currentPassword.set('OldPassword123');
    component.newPassword.set('NewPassword123');
    component.confirmPassword.set('NewPassword123');
    component.emailPassword.set('Password123');
    component.emailCode.set('123456');
    component.googlePassword.set('Password123');
    component.deletionPassword.set('Password123');
    component.deletionCode.set('123456');
    component.deletionConfirmed.set(true);

    component.closeForm();

    expect(component.currentPassword()).toBe('');
    expect(component.newPassword()).toBe('');
    expect(component.confirmPassword()).toBe('');
    expect(component.emailPassword()).toBe('');
    expect(component.emailCode()).toBe('');
    expect(component.googlePassword()).toBe('');
    expect(component.deletionPassword()).toBe('');
    expect(component.deletionCode()).toBe('');
    expect(component.deletionConfirmed()).toBe(false);
  });

  it('rejects invalid email', async () => {
    component.newEmail.set('invalid');

    await component.requestEmailCode();

    expect(component.validationError()).toBeTruthy();
  });

  it('rejects mismatched passwords', async () => {
    component.newPassword.set('Password123');
    component.confirmPassword.set('Password456');

    await component.savePassword();

    expect(component.validationError()).toBeTruthy();
  });

  it('requires explicit account deletion confirmation', async () => {
    component.deletionConfirmed.set(false);

    await component.deleteAccount();

    expect(component.validationError()).toBeTruthy();
  });

  it('switches to light theme', () => {
    const previous = component.theme.mode();

    try {
      component.theme.setTheme('light');
      expect(component.theme.mode()).toBe('light');
    } finally {
      component.theme.setTheme(previous);
    }
  });

  it('switches to dark theme', () => {
    const previous = component.theme.mode();

    try {
      component.theme.setTheme('dark');
      expect(component.theme.mode()).toBe('dark');
    } finally {
      component.theme.setTheme(previous);
    }
  });

  it('starts without active account form', () => {
    expect(component.activeForm()).toBeNull();
  });

  it('starts without validation errors', () => {
    expect(component.validationError()).toBeNull();
  });

});