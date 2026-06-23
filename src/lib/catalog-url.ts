import type {
  CatalogSortDir,
  CatalogSortField,
  CatalogView,
} from './types';

/**
 * Full catalog URL state. Empty / undefined / default values are omitted
 * from the resulting querystring by `buildCatalogUrl`.
 */
export interface CatalogUrlState {
  system?: string;
  genre?: string;
  year?: number;
  view: CatalogView;
  sort?: CatalogSortField;
  dir?: CatalogSortDir;
  page: number;
}

const PATH = '/games';

/**
 * Serialise the catalog state to a canonical URL.
 * - Canonical key order: system, genre, year, view, sort, dir, page.
 * - `view=grid`, `dir=asc`, `page=1` are defaults and are omitted.
 * - `sort` / `dir` are omitted when `view !== 'list'`.
 * - Empty / undefined filters are omitted.
 */
export function buildCatalogUrl(state: CatalogUrlState): string {
  const params = new URLSearchParams();

  if (state.system && state.system.trim() !== '') {
    params.set('system', state.system.trim());
  }
  if (state.genre && state.genre.trim() !== '') {
    params.set('genre', state.genre.trim());
  }
  if (typeof state.year === 'number' && Number.isFinite(state.year)) {
    params.set('year', String(state.year));
  }
  if (state.view === 'list') {
    params.set('view', 'list');
    if (state.sort && state.sort !== 'title') {
      params.set('sort', state.sort);
    } else if (state.sort === 'title' && state.dir === 'desc') {
      params.set('sort', 'title');
    }
    if (state.dir === 'desc') {
      params.set('dir', 'desc');
    }
  }
  if (state.page > 1) {
    params.set('page', String(state.page));
  }

  const qs = params.toString();
  return qs ? `${PATH}?${qs}` : PATH;
}

/**
 * Build the URL for clicking a list-view column header.
 * - Same column: toggle direction (asc ↔ desc).
 * - Different column: switch to it with `asc` default.
 * - Always resets `page` to 1.
 * - Forces `view='list'` (a header click only happens in list view).
 */
export function nextSortLink(
  current: CatalogUrlState,
  column: CatalogSortField,
): string {
  const activeSort = current.sort ?? 'title';
  const activeDir = current.dir ?? 'asc';
  const nextDir: CatalogSortDir =
    activeSort === column && activeDir === 'asc' ? 'desc' : 'asc';

  return buildCatalogUrl({
    ...current,
    view: 'list',
    sort: column,
    dir: nextDir,
    page: 1,
  });
}

/**
 * Build the URL for the view-toggle (Grid / List).
 * - Preserves filters and current page.
 * - Drops `sort` / `dir` (list-view-only state).
 */
export function toggleViewLink(
  current: CatalogUrlState,
  newView: CatalogView,
): string {
  return buildCatalogUrl({
    system: current.system,
    genre: current.genre,
    year: current.year,
    view: newView,
    page: current.page,
  });
}

/**
 * Build a pagination link from the current state, replacing only `page`.
 * All filters, view, and sort are preserved verbatim.
 */
export function paginateLink(
  current: CatalogUrlState,
  page: number,
): string {
  return buildCatalogUrl({ ...current, page });
}
