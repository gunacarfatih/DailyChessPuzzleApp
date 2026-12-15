import { computed, signal } from '@angular/core';
import { map, Observable } from 'rxjs';

import { ApiError } from '../models/api-error';
import { FeatureResource } from './feature-resource';
import { FeatureStoreScope } from './feature-store-scope';

interface PageResponse {
  page: number;
  pageSize: number;
  hasNextPage: boolean;
  items: unknown[];
}

function itemIdentity(value: unknown): string {
  if (typeof value !== 'object' || value === null) {
    return JSON.stringify(value) ?? String(value);
  }

  const item = value as Record<string, unknown>;

  if (typeof item['requestId'] === 'string') {
    return `request:${item['requestId']}`;
  }

  if (typeof item['publicId'] === 'string') {
    return `user:${item['publicId']}`;
  }

  const user = item['user'];

  if (typeof user === 'object' && user !== null) {
    const publicId = (
      user as Record<string, unknown>
    )['publicId'];

    if (typeof publicId === 'string') {
      return `user:${publicId}`;
    }
  }

  return JSON.stringify(value);
}

export class PagedFeatureResource<T extends PageResponse> {
  private readonly resource: FeatureResource<T>;

  private readonly queryKey = signal<string | null>(null);

  readonly data;
  readonly state;
  readonly loading;
  readonly error;
  readonly ready;

  readonly hasNextPage = computed(() =>
    this.data()?.hasNextPage ?? false,
  );

  readonly nextPage = computed(() => {
    const current = this.data();

    if (!current) {
      return 1;
    }

    return current.hasNextPage
      ? current.page + 1
      : null;
  });

  constructor(
    private readonly scope: FeatureStoreScope,
    key: string,
  ) {
    this.resource = new FeatureResource<T>(scope, key);

    this.data = this.resource.data;
    this.state = this.resource.state;
    this.loading = this.resource.loading;
    this.error = this.resource.error;
    this.ready = this.resource.ready;
  }

  loadPage(
    page: number,
    pageSize: number,
    request: () => Observable<T>,
    queryKey = '',
  ): Promise<T | null> {
    this.scope.synchronize();

    if (
      !this.scope.authenticated()
      || !Number.isSafeInteger(page)
      || page < 1
      || !Number.isSafeInteger(pageSize)
      || pageSize < 1
      || pageSize > 100
    ) {
      return Promise.resolve(null);
    }

    const current = this.data();

    if (page > 1) {
      if (
        this.loading()
        || !current
        || this.queryKey() !== queryKey
        || current.pageSize !== pageSize
        || !current.hasNextPage
        || page !== current.page + 1
      ) {
        return Promise.resolve(null);
      }
    }

    if (page === 1) {
      this.reset();
      this.queryKey.set(queryKey);
    }

    const previousItems =
      page === 1 ? [] : current?.items ?? [];

    return this.resource.load(
      () => request().pipe(
        map(response => {
          if (
            response.page !== page
            || response.pageSize !== pageSize
            || response.items.length > pageSize
            || (
              response.hasNextPage
              && response.items.length === 0
            )
          ) {
            throw new ApiError(
              'invalidResponse',
              null,
              'INVALID_PAGINATION_RESPONSE',
            );
          }

          const items = new Map<string, unknown>();

          for (const item of previousItems) {
            items.set(itemIdentity(item), item);
          }

          for (const item of response.items) {
            items.set(itemIdentity(item), item);
          }

          return {
            ...response,
            items: [...items.values()],
          } as T;
        }),
      ),
      { preserveData: page > 1 },
    );
  }

  reset(): void {
    this.queryKey.set(null);
    this.resource.reset();
  }
}
