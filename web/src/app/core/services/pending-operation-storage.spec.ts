import { vi } from 'vitest';

import {
  PendingOperationStorage,
} from './pending-operation-storage';

interface Payload {
  move: string;
}

describe('PendingOperationStorage', () => {
  const owner = 'user:1:client-1';
  const otherOwner = 'user:2:client-1';

  const resourceId =
    '12345678-1234-4234-8234-123456789abc';

  const operationId =
    '22345678-1234-4234-8234-123456789abc';

  const secondOperationId =
    '32345678-1234-4234-8234-123456789abc';

  const payload: Payload = { move: 'e2e4' };

  const validate = (value: unknown): value is Payload =>
    typeof value === 'object' &&
    value !== null &&
    'move' in value &&
    typeof value.move === 'string' &&
    /^[a-h][1-8][a-h][1-8]$/.test(value.move);

  let storage: PendingOperationStorage<Payload>;

  function key(account = owner): string {
    return `checkrix-pending-v1:rush:${encodeURIComponent(account)}`;
  }

  beforeEach(() => {
    sessionStorage.clear();

    storage = new PendingOperationStorage(
      'rush',
      validate,
    );
  });

  afterEach(() => {
    vi.restoreAllMocks();
    sessionStorage.clear();
  });

  it('returns null when no operation exists', () => {
    expect(storage.load(owner)).toBeNull();
  });

  it('persists and restores a valid operation', () => {
    expect(storage.save(
      owner, resourceId, operationId, payload,
    )).toBe(true);

    expect(storage.load(owner)).toMatchObject({
      schemaVersion: 1,
      owner,
      module: 'rush',
      resourceId,
      operationId,
      payload,
    });
  });

  it('records a valid creation timestamp', () => {
    const before = Date.now();

    storage.save(
      owner, resourceId, operationId, payload,
    );

    const record = storage.load(owner)!;

    expect(record.createdAt).toBeGreaterThanOrEqual(before);
    expect(record.createdAt).toBeLessThanOrEqual(Date.now());
  });

  it('restores operations through a new storage instance', () => {
    storage.save(
      owner, resourceId, operationId, payload,
    );

    const replacement = new PendingOperationStorage(
      'rush',
      validate,
    );

    expect(replacement.load(owner)?.payload)
      .toEqual(payload);
  });

  it('isolates operations between accounts', () => {
    storage.save(
      owner, resourceId, operationId, payload,
    );

    expect(storage.load(otherOwner)).toBeNull();
    expect(storage.load(owner)).not.toBeNull();
  });

  it('isolates guest and authenticated operations', () => {
    storage.save(
      'guest:client-1',
      resourceId,
      operationId,
      payload,
    );

    expect(storage.load(owner)).toBeNull();
    expect(storage.load('guest:client-1')).not.toBeNull();
  });

  it('isolates operations between game modules', () => {
    storage.save(
      owner, resourceId, operationId, payload,
    );

    const practice = new PendingOperationStorage(
      'practice',
      validate,
    );

    expect(practice.load(owner)).toBeNull();
    expect(storage.load(owner)).not.toBeNull();
  });

  it('rejects blank owners', () => {
    expect(storage.save(
      '   ', resourceId, operationId, payload,
    )).toBe(false);
  });

  it('rejects invalid resource identifiers', () => {
    expect(storage.save(
      owner, 'invalid', operationId, payload,
    )).toBe(false);
  });

  it('rejects invalid operation identifiers', () => {
    expect(storage.save(
      owner, resourceId, 'invalid', payload,
    )).toBe(false);
  });

  it('rejects invalid payloads', () => {
    expect(storage.save(
      owner,
      resourceId,
      operationId,
      { move: 'invalid' },
    )).toBe(false);
  });

  it('clears a matching operation', () => {
    storage.save(
      owner, resourceId, operationId, payload,
    );

    expect(storage.clear(owner, operationId)).toBe(true);
    expect(storage.load(owner)).toBeNull();
  });

  it('preserves operations when identifiers do not match', () => {
    storage.save(
      owner, resourceId, operationId, payload,
    );

    expect(storage.clear(
      owner, secondOperationId,
    )).toBe(false);

    expect(storage.load(owner)?.operationId)
      .toBe(operationId);
  });

  it('prevents old operations from clearing replacements', () => {
    storage.save(
      owner, resourceId, operationId, payload,
    );

    storage.save(
      owner,
      resourceId,
      secondOperationId,
      { move: 'd2d4' },
    );

    expect(storage.clear(owner, operationId)).toBe(false);

    expect(storage.load(owner)?.operationId)
      .toBe(secondOperationId);
  });

  it('allows clearing nonexistent operations', () => {
    expect(storage.clear(owner, operationId)).toBe(true);
  });

  it('removes malformed JSON', () => {
    sessionStorage.setItem(key(), '{invalid');

    expect(storage.load(owner)).toBeNull();
    expect(sessionStorage.getItem(key())).toBeNull();
  });

  it('rejects unsupported schema versions', () => {
    storage.save(
      owner, resourceId, operationId, payload,
    );

    const record = storage.load(owner)!;

    sessionStorage.setItem(
      key(),
      JSON.stringify({ ...record, schemaVersion: 2 }),
    );

    expect(storage.load(owner)).toBeNull();
    expect(sessionStorage.getItem(key())).toBeNull();
  });

  it('rejects records with mismatched owners', () => {
    storage.save(
      owner, resourceId, operationId, payload,
    );

    const record = storage.load(owner)!;

    sessionStorage.setItem(
      key(),
      JSON.stringify({ ...record, owner: otherOwner }),
    );

    expect(storage.load(owner)).toBeNull();
  });

  it('rejects records with mismatched modules', () => {
    storage.save(
      owner, resourceId, operationId, payload,
    );

    const record = storage.load(owner)!;

    sessionStorage.setItem(
      key(),
      JSON.stringify({ ...record, module: 'battle' }),
    );

    expect(storage.load(owner)).toBeNull();
  });

  it('rejects invalid creation timestamps', () => {
    storage.save(
      owner, resourceId, operationId, payload,
    );

    const record = storage.load(owner)!;

    sessionStorage.setItem(
      key(),
      JSON.stringify({ ...record, createdAt: -1 }),
    );

    expect(storage.load(owner)).toBeNull();
  });

  it('handles storage write failures safely', () => {
    vi.spyOn(Storage.prototype, 'setItem')
      .mockImplementation(() => {
        throw new Error('Storage unavailable');
      });

    expect(storage.save(
      owner, resourceId, operationId, payload,
    )).toBe(false);
  });

  it('handles storage read failures safely', () => {
    vi.spyOn(Storage.prototype, 'getItem')
      .mockImplementation(() => {
        throw new Error('Storage unavailable');
      });

    expect(storage.load(owner)).toBeNull();
  });

  it('handles storage removal failures safely', () => {
    vi.spyOn(Storage.prototype, 'removeItem')
      .mockImplementation(() => {
        throw new Error('Storage unavailable');
      });

    expect(storage.clear(owner)).toBe(false);
  });
});
