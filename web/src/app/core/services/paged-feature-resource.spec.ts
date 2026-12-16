import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { of, Subject } from 'rxjs';
import { vi } from 'vitest';

import { AuthSessionStore } from './auth-session-store';
import { FeatureStoreScope } from './feature-store-scope';
import { PagedFeatureResource } from './paged-feature-resource';

interface Item {
  publicId: string;
  username: string;
}

interface Page {
  page: number;
  pageSize: number;
  hasNextPage: boolean;
  items: Item[];
}

describe('PagedFeatureResource', () => {
  let resource: PagedFeatureResource<Page>;

  const generation = signal(1);
  const authenticated = signal(true);

  const first: Item = {
    publicId: 'player-1',
    username: 'First',
  };

  const second: Item = {
    publicId: 'player-2',
    username: 'Second',
  };

  function page(
    number = 1,
    items: Item[] = [first],
    hasNextPage = true,
    pageSize = 20,
  ): Page {
    return {
      page: number,
      pageSize,
      hasNextPage,
      items,
    };
  }

  beforeEach(() => {
    generation.set(1);
    authenticated.set(true);

    TestBed.configureTestingModule({
      providers: [
        {
          provide: AuthSessionStore,
          useValue: {
            generation,
            isAuthenticated: authenticated,
          },
        },
      ],
    });

    resource = TestBed.runInInjectionContext(() =>
      new PagedFeatureResource<Page>(
        new FeatureStoreScope(),
        'test-page',
      ),
    );
  });

  it('starts without loaded data', () => {
    expect(resource.data()).toBeNull();
    expect(resource.nextPage()).toBe(1);
    expect(resource.hasNextPage()).toBe(false);
  });

  it('loads the first page', async () => {
    const response = page();

    await resource.loadPage(
      1, 20, () => of(response),
    );

    expect(resource.data()).toEqual(response);
    expect(resource.nextPage()).toBe(2);
  });

  it('rejects unauthenticated requests', async () => {
    authenticated.set(false);

    const request = vi.fn(() => of(page()));

    expect(await resource.loadPage(
      1, 20, request,
    )).toBeNull();

    expect(request).not.toHaveBeenCalled();
  });

  it('rejects invalid page numbers', async () => {
    const request = vi.fn(() => of(page()));

    for (const value of [0, -1, 1.5, Infinity, NaN]) {
      expect(await resource.loadPage(
        value, 20, request,
      )).toBeNull();
    }

    expect(request).not.toHaveBeenCalled();
  });

  it('rejects invalid page sizes', async () => {
    const request = vi.fn(() => of(page()));

    for (const value of [0, -1, 101, 1.5, Infinity]) {
      expect(await resource.loadPage(
        1, value, request,
      )).toBeNull();
    }

    expect(request).not.toHaveBeenCalled();
  });

  it('accepts the maximum page size', async () => {
    await resource.loadPage(
      1, 100,
      () => of(page(1, [first], false, 100)),
    );

    expect(resource.data()?.pageSize).toBe(100);
  });

  it('rejects a second page without a first page', async () => {
    const request = vi.fn(() => of(page(2)));

    expect(await resource.loadPage(
      2, 20, request,
    )).toBeNull();

    expect(request).not.toHaveBeenCalled();
  });

  it('appends the next sequential page', async () => {
    await resource.loadPage(
      1, 20, () => of(page()),
    );

    await resource.loadPage(
      2, 20,
      () => of(page(2, [second], false)),
    );

    expect(resource.data()?.items)
      .toEqual([first, second]);

    expect(resource.nextPage()).toBeNull();
  });

  it('deduplicates records by public identifier', async () => {
    await resource.loadPage(
      1, 20, () => of(page()),
    );

    const changed = {
      ...first,
      username: 'Updated',
    };

    await resource.loadPage(
      2, 20,
      () => of(page(2, [changed, second], false)),
    );

    expect(resource.data()?.items)
      .toEqual([changed, second]);
  });

  it('rejects nonsequential pages', async () => {
    await resource.loadPage(
      1, 20, () => of(page()),
    );

    const request = vi.fn(() => of(page(3)));

    expect(await resource.loadPage(
      3, 20, request,
    )).toBeNull();

    expect(request).not.toHaveBeenCalled();
  });

  it('rejects a changed page size', async () => {
    await resource.loadPage(
      1, 20, () => of(page()),
    );

    const request = vi.fn(() =>
      of(page(2, [second], false, 30)),
    );

    expect(await resource.loadPage(
      2, 30, request,
    )).toBeNull();

    expect(request).not.toHaveBeenCalled();
  });

  it('rejects a changed query key', async () => {
    await resource.loadPage(
      1, 20, () => of(page()), 'first-query',
    );

    const request = vi.fn(() => of(page(2)));

    expect(await resource.loadPage(
      2, 20, request, 'second-query',
    )).toBeNull();

    expect(request).not.toHaveBeenCalled();
  });

  it('replaces data when loading a new first page', async () => {
    await resource.loadPage(
      1, 20, () => of(page()), 'first-query',
    );

    await resource.loadPage(
      1, 20,
      () => of(page(1, [second], false)),
      'second-query',
    );

    expect(resource.data()?.items).toEqual([second]);
  });

  it('rejects requests after the final page', async () => {
    await resource.loadPage(
      1, 20,
      () => of(page(1, [first], false)),
    );

    const request = vi.fn(() => of(page(2)));

    expect(await resource.loadPage(
      2, 20, request,
    )).toBeNull();

    expect(request).not.toHaveBeenCalled();
  });

  it('rejects mismatched response page numbers', async () => {
    await resource.loadPage(
      1, 20, () => of(page(2)),
    );

    expect(resource.data()).toBeNull();
    expect(resource.error()).not.toBeNull();
  });

  it('rejects empty pages claiming additional results', async () => {
    await resource.loadPage(
      1, 20, () => of(page(1, [], true)),
    );

    expect(resource.data()).toBeNull();
    expect(resource.error()).not.toBeNull();
  });

  it('discards delayed responses after account change', async () => {
    const response = new Subject<Page>();

    const pending = resource.loadPage(
      1, 20, () => response,
    );

    generation.set(2);

    response.next(page());
    response.complete();

    await pending;

    expect(resource.data()).toBeNull();
  });

  it('clears pagination state on reset', async () => {
    await resource.loadPage(
      1, 20, () => of(page()),
    );

    resource.reset();

    expect(resource.data()).toBeNull();
    expect(resource.nextPage()).toBe(1);
    expect(resource.hasNextPage()).toBe(false);
  });
});
