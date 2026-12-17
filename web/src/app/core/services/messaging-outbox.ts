import { isGuid } from '../models/feature-validation';
import type { SendMessageRequest } from '../models/messaging';

interface OutboxItem {
  readonly conversationId: string;
  readonly request: SendMessageRequest;
  readonly createdAtUtc?: string;
}
interface StoredItem extends OutboxItem {
  owner: number;
  key: string;
  order?: number;
}

export class MessagingOutbox {
  private open(): Promise<IDBDatabase> {
    return new Promise((resolve, reject) => {
      const request = indexedDB.open('checkrix-messaging-outbox-v1', 1);
      request.onupgradeneeded = () => {
        const store = request.result.createObjectStore('messages', { keyPath: 'order', autoIncrement: true });
        store.createIndex('key', 'key', { unique: true });
        store.createIndex('owner', 'owner');
      };
      request.onerror = () => reject(request.error);
      request.onblocked = () => reject(new Error('Outbox blocked'));
      request.onsuccess = () => resolve(request.result);
    });
  }

  private async transaction<T>(mode: IDBTransactionMode, run: (store: IDBObjectStore, set: (value: T) => void) => void): Promise<T> {
    const db = await this.open();
    try {
      return await new Promise<T>((resolve, reject) => {
        const tx = db.transaction('messages', mode);
        let result: T;
        tx.oncomplete = () => resolve(result);
        tx.onabort = () => reject(tx.error ?? new Error('Outbox transaction aborted'));
        tx.onerror = () => reject(tx.error);
        try { run(tx.objectStore('messages'), value => { result = value; }); }
        catch (error) { tx.abort(); reject(error); }
      });
    } finally { db.close(); }
  }

  private key(owner: number, item: OutboxItem): string {
    return `${owner}:${item.conversationId}:${item.request.clientMessageId}`;
  }

  load(owner: number, conversationId: string): Promise<OutboxItem[]> {
    return this.transaction('readonly', (store, set) => {
      const request = store.index('owner').getAll(owner);
      request.onsuccess = () => {
        const items = (request.result as StoredItem[]).filter(item =>
          item.owner === owner && item.conversationId === conversationId &&
          isGuid(item.conversationId) && isGuid(item.request?.clientMessageId) &&
          typeof item.request?.content === 'string' && item.request.content.trim().length > 0 &&
          item.request.content.length <= 1000 && item.key === this.key(owner, item));
        set(items.sort((a, b) => (a.order ?? 0) - (b.order ?? 0)));
      };
    });
  }

  add(owner: number, item: OutboxItem): Promise<void> {
    return this.transaction('readwrite', (store, set) => {
      const count = store.index('owner').count(owner);
      count.onsuccess = () => {
        if (count.result >= 100) { store.transaction.abort(); return; }
        store.add({ ...item, owner, key: this.key(owner, item) });
        set(undefined);
      };
    });
  }

  remove(owner: number, item: OutboxItem): Promise<void> {
    return this.transaction('readwrite', (store, set) => {
      const request = store.index('key').getKey(this.key(owner, item));
      request.onsuccess = () => {
        if (request.result !== undefined) store.delete(request.result);
        set(undefined);
      };
    });
  }
}
