import { TestBed } from '@angular/core/testing';
import { ClientId } from './client-id';

describe('ClientId', () => {
  const key = 'checkrix.client_id';

  beforeEach(() => {
    localStorage.removeItem(key);
    TestBed.configureTestingModule({});
  });

  afterEach(() => {
    localStorage.removeItem(key);
  });

  it('should generate a UUID', () => {
    const service = TestBed.inject(ClientId);

    expect(service.getClientId()).toMatch(
      /^[0-9a-f-]{36}$/i,
    );
  });

  it('should return a stable client ID', () => {
    const service = TestBed.inject(ClientId);

    expect(service.getClientId()).toBe(
      service.getClientId(),
    );
  });

  it('should restore a stored client ID', () => {
    const id = '12345678-1234-4234-8234-123456789012';

    localStorage.setItem(key, id);

    expect(
      TestBed.inject(ClientId).getClientId(),
    ).toBe(id);
  });

  it('should replace an invalid stored ID', () => {
    localStorage.setItem(key, 'invalid');

    expect(
      TestBed.inject(ClientId).getClientId(),
    ).not.toBe('invalid');
  });
});