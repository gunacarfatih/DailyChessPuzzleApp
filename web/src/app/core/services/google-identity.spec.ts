import { DOCUMENT } from '@angular/common';
import { TestBed } from '@angular/core/testing';
import { vi } from 'vitest';

import {
  GoogleIdentity,
  GoogleIdentityApi,
} from './google-identity';

import {
  GoogleAuthConfig,
} from '../constants/google-auth';

describe('GoogleIdentity', () => {
  let service: GoogleIdentity;
  let testDocument: Document;
  let browserWindow: {
    google?: {
      accounts: {
        id: GoogleIdentityApi;
      };
    };
  };

  const api: GoogleIdentityApi = {
    initialize: vi.fn(),
    renderButton: vi.fn(),
  };

  beforeEach(() => {
    testDocument =
      document.implementation.createHTMLDocument('Google test');

    browserWindow = {};

    Object.defineProperty(testDocument, 'defaultView', {
      configurable: true,
      value: browserWindow,
    });

    TestBed.configureTestingModule({
      providers: [
        {
          provide: DOCUMENT,
          useValue: testDocument,
        },
      ],
    });

    service = TestBed.inject(GoogleIdentity);
  });

  afterEach(() => {
    vi.useRealTimers();
    testDocument.head.replaceChildren();
  });

  function script(): HTMLScriptElement {
    return testDocument.querySelector('script')!;
  }

  function installApi(): void {
    browserWindow.google = {
      accounts: {
        id: api,
      },
    };
  }

  it('should reuse an existing Google API', async () => {
    installApi();

    expect(await service.load()).toBe(api);

    expect(
      testDocument.querySelectorAll('script').length,
    ).toBe(0);
  });

  it('should create the official Google script', async () => {
    const pending = service.load();

    expect(script().src).toBe(GoogleAuthConfig.scriptUrl);
    expect(script().async).toBe(true);
    expect(script().defer).toBe(true);

    installApi();

    script().dispatchEvent(new Event('load'));

    expect(await pending).toBe(api);
  });

  it('should share concurrent loading operations', async () => {
    const first = service.load();
    const second = service.load();

    expect(first).toBe(second);

    expect(
      testDocument.querySelectorAll('script').length,
    ).toBe(1);

    installApi();

    script().dispatchEvent(new Event('load'));

    expect(await first).toBe(api);
    expect(await second).toBe(api);
  });

  it('should reject when the script fails', async () => {
    const pending = service.load();

    const assertion = expect(pending)
      .rejects.toThrow('GOOGLE_SCRIPT_FAILED');

    script().dispatchEvent(new Event('error'));

    await assertion;

    expect(
      testDocument.querySelector('script'),
    ).toBeNull();
  });

  it('should reject a missing Google API', async () => {
    const pending = service.load();

    const assertion = expect(pending)
      .rejects.toThrow('GOOGLE_IDENTITY_UNAVAILABLE');

    script().dispatchEvent(new Event('load'));

    await assertion;
  });

  it('should allow retry after script failure', async () => {
    const first = service.load();

    const assertion = expect(first)
      .rejects.toThrow('GOOGLE_SCRIPT_FAILED');

    script().dispatchEvent(new Event('error'));

    await assertion;

    const second = service.load();

    expect(second).not.toBe(first);

    installApi();

    script().dispatchEvent(new Event('load'));

    expect(await second).toBe(api);
  });

  it('should reject when SDK loading times out', async () => {
    vi.useFakeTimers();

    const pending = service.load();

    const assertion = expect(pending)
      .rejects.toThrow('GOOGLE_SCRIPT_TIMEOUT');

    await vi.advanceTimersByTimeAsync(15000);

    await assertion;

    expect(
      testDocument.querySelector('script'),
    ).toBeNull();
  });
});