import { isGuid } from '../models/feature-validation';

export type PendingOperationModule =
  | 'rush'
  | 'practice'
  | 'battle'
  | 'messaging';

export interface PendingOperationRecord<T> {
  readonly schemaVersion: 1;
  readonly owner: string;
  readonly module: PendingOperationModule;
  readonly resourceId: string;
  readonly operationId: string;
  readonly createdAt: number;
  readonly payload: T;
}

export class PendingOperationStorage<T> {
  private readonly prefix = 'checkrix-pending-v1';

  constructor(
    private readonly module: PendingOperationModule,
    private readonly validatePayload: (
      value: unknown,
    ) => value is T,
  ) {}

  save(
    owner: string,
    resourceId: string,
    operationId: string,
    payload: T,
  ): boolean {
    if (
      !owner.trim() ||
      !isGuid(resourceId) ||
      !isGuid(operationId) ||
      !this.validatePayload(payload)
    ) {
      return false;
    }

    const record: PendingOperationRecord<T> = {
      schemaVersion: 1,
      owner,
      module: this.module,
      resourceId,
      operationId,
      createdAt: Date.now(),
      payload,
    };

    try {
      sessionStorage.setItem(
        this.key(owner),
        JSON.stringify(record),
      );

      return true;
    } catch {
      return false;
    }
  }

  load(owner: string): PendingOperationRecord<T> | null {
    if (!owner.trim()) {
      return null;
    }

    try {
      const raw = sessionStorage.getItem(this.key(owner));

      if (raw === null) {
        return null;
      }

      const value: unknown = JSON.parse(raw);

      if (!this.isValidRecord(value, owner)) {
        this.clear(owner);
        return null;
      }

      return value;
    } catch {
      this.clear(owner);
      return null;
    }
  }

  clear(
    owner: string,
    expectedOperationId?: string,
  ): boolean {
    try {
      const key = this.key(owner);

      if (expectedOperationId !== undefined) {
        const raw = sessionStorage.getItem(key);

        if (raw === null) {
          return true;
        }

        const value: unknown = JSON.parse(raw);

        if (
          typeof value !== 'object' ||
          value === null ||
          !('operationId' in value) ||
          value.operationId !== expectedOperationId
        ) {
          return false;
        }
      }

      sessionStorage.removeItem(key);
      return true;
    } catch {
      return false;
    }
  }

  private isValidRecord(
    value: unknown,
    owner: string,
  ): value is PendingOperationRecord<T> {
    if (typeof value !== 'object' || value === null) {
      return false;
    }

    const record = value as Record<string, unknown>;

    return (
      record['schemaVersion'] === 1 &&
      record['owner'] === owner &&
      record['module'] === this.module &&
      isGuid(record['resourceId']) &&
      isGuid(record['operationId']) &&
      typeof record['createdAt'] === 'number' &&
      Number.isSafeInteger(record['createdAt']) &&
      record['createdAt'] > 0 &&
      this.validatePayload(record['payload'])
    );
  }

  private key(owner: string): string {
    return [
      this.prefix,
      this.module,
      encodeURIComponent(owner),
    ].join(':');
  }
}
