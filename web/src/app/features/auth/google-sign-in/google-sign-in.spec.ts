import { getTranslocoTestingModule } from '../../../core/i18n/transloco-testing';
import {
  ComponentFixture,
  TestBed,
} from '@angular/core/testing';

import { vi } from 'vitest';

import { GoogleSignIn } from './google-sign-in';

import {
  GoogleIdentity,
  GoogleIdentityApi,
  GoogleCredential,
} from '../../../core/services/google-identity';

import {
  GoogleAuthConfig,
} from '../../../core/constants/google-auth';

describe('GoogleSignIn', () => {
  let fixture: ComponentFixture<GoogleSignIn>;
  let callback: (response: GoogleCredential) => void;

  const initialize = vi.fn(
    (options: Parameters<GoogleIdentityApi['initialize']>[0]) => {
      callback = options.callback;
    },
  );

  const renderButton = vi.fn();

  const api: GoogleIdentityApi = {
    initialize,
    renderButton,
  };

  const load = vi.fn<() => Promise<GoogleIdentityApi>>();

  beforeEach(async () => {
    vi.clearAllMocks();

    load.mockResolvedValue(api);

    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), GoogleSignIn],
      providers: [
        {
          provide: GoogleIdentity,
          useValue: { load },
        },
      ],
    }).compileComponents();

    fixture = TestBed.createComponent(GoogleSignIn);
    fixture.detectChanges();
  });

  function button(): HTMLButtonElement {
    return fixture.nativeElement.querySelector('button');
  }

  async function activate(): Promise<void> {
    button().click();
    await fixture.whenStable();
    fixture.detectChanges();
  }

  it('should not load Google SDK automatically', () => {
    expect(load).not.toHaveBeenCalled();
  });

  it('should initialize Google after user interaction', async () => {
    await activate();

    expect(load).toHaveBeenCalledTimes(1);

    expect(initialize).toHaveBeenCalledWith(
      expect.objectContaining({
        client_id: GoogleAuthConfig.clientId,
        auto_select: false,
      }),
    );
  });

  it('should render the official Google button', async () => {
    await activate();

    expect(renderButton).toHaveBeenCalledTimes(1);

    expect(renderButton).toHaveBeenCalledWith(
      expect.any(HTMLElement),
      expect.objectContaining({
        size: 'large',
        locale: 'en',
      }),
    );
  });

  it('should emit a valid Google credential', async () => {
    const received = vi.fn();

    fixture.componentInstance.credential.subscribe(received);

    await activate();

    callback({ credential: 'google-id-token' });

    expect(received).toHaveBeenCalledWith('google-id-token');
  });

  it('should ignore empty credentials', async () => {
    const received = vi.fn();

    fixture.componentInstance.credential.subscribe(received);

    await activate();

    callback({ credential: '' });

    expect(received).not.toHaveBeenCalled();
  });

  it('should prevent initialization when disabled', () => {
    fixture.componentRef.setInput('disabled', true);
    fixture.detectChanges();

    expect(button().disabled).toBe(true);

    button().click();

    expect(load).not.toHaveBeenCalled();
  });

  it('should ignore credentials when disabled', async () => {
    const received = vi.fn();

    fixture.componentInstance.credential.subscribe(received);

    await activate();

    fixture.componentRef.setInput('disabled', true);
    fixture.detectChanges();

    callback({ credential: 'google-id-token' });

    expect(received).not.toHaveBeenCalled();
  });

  it('should ignore callbacks after destruction', async () => {
    const received = vi.fn();

    fixture.componentInstance.credential.subscribe(received);

    await activate();

    fixture.destroy();

    callback({ credential: 'google-id-token' });

    expect(received).not.toHaveBeenCalled();
  });

  it('should display an error when SDK loading fails', async () => {
    load.mockRejectedValueOnce(new Error('SDK unavailable'));

    await activate();

    expect(
      fixture.nativeElement.querySelector('[role="alert"]'),
    ).not.toBeNull();

    expect(renderButton).not.toHaveBeenCalled();
  });

  it('should allow retry after SDK loading failure', async () => {
    load.mockRejectedValueOnce(new Error('SDK unavailable'));

    await activate();
    await activate();

    expect(load).toHaveBeenCalledTimes(2);
    expect(renderButton).toHaveBeenCalledTimes(1);
  });
});