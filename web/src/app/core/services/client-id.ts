import { createOperationId } from './operation-id';
import { Injectable } from '@angular/core';

@Injectable({
  providedIn: 'root',
})
export class ClientId {
  private readonly storageKey = 'checkrix.client_id';

  private cachedId: string | null = null;

  getClientId(): string {
    if (this.cachedId) {
      return this.cachedId;
    }

    try {
      const stored = localStorage.getItem(this.storageKey);

      if (stored && this.isValid(stored)) {
        this.cachedId = stored;
        return stored;
      }
    } catch {
      // Storage may be unavailable.
    }

    const generated = createOperationId();

    this.cachedId = generated;

    try {
      localStorage.setItem(this.storageKey, generated);
    } catch {
      // Keep the generated ID in memory.
    }

    return generated;
  }

  private isValid(value: string): boolean {
    return /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i
      .test(value);
  }
}