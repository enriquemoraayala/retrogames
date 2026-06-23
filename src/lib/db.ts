import type {
  CatalogFacets,
  CatalogQuery,
  CatalogSortDir,
  CatalogSortField,
  Game,
  PaginatedGames,
  PublicGame,
  SearchFilters,
} from './types';
import { CATALOG_SORT_FIELDS, DEFAULT_PAGE_SIZE, MAX_PAGE_SIZE } from './types';

/**
 * Strip server-side-only fields from a row before exposing it to any
 * public surface (HTML, JSON, etc.). Currently removes `rom_path`.
 */
export function toPublicGame(row: Game): PublicGame {
  const { rom_path: _romPath, ...publicGame } = row;
  return publicGame;
}

function clampLimit(limit: number): number {
  if (!Number.isFinite(limit) || limit <= 0) return DEFAULT_PAGE_SIZE;
  return Math.min(Math.floor(limit), MAX_PAGE_SIZE);
}

function clampPage(page: number): number {
  if (!Number.isFinite(page) || page <= 0) return 1;
  return Math.floor(page);
}

/**
 * Build the WHERE clause and bind parameters for the given search filters.
 * Shared between `searchGames` (full search) and `getCatalogGames`
 * (catalog subset). Empty/undefined values are skipped (no filter).
 */
function buildWhere(filters: SearchFilters): {
  where: string;
  params: (string | number)[];
} {
  const clauses: string[] = [];
  const params: (string | number)[] = [];

  if (filters.title && filters.title.trim() !== '') {
    clauses.push('title LIKE ? COLLATE NOCASE');
    params.push(`%${filters.title.trim()}%`);
  }
  if (filters.system && filters.system.trim() !== '') {
    clauses.push('system = ?');
    params.push(filters.system.trim());
  }
  if (typeof filters.year === 'number' && Number.isFinite(filters.year)) {
    clauses.push('release_year = ?');
    params.push(filters.year);
  }
  if (filters.developer && filters.developer.trim() !== '') {
    clauses.push('developer = ?');
    params.push(filters.developer.trim());
  }
  if (filters.genre && filters.genre.trim() !== '') {
    clauses.push('genre = ?');
    params.push(filters.genre.trim());
  }
  if (filters.host_machine && filters.host_machine.trim() !== '') {
    clauses.push('host_machine = ?');
    params.push(filters.host_machine.trim());
  }

  return {
    where: clauses.length > 0 ? `WHERE ${clauses.join(' AND ')}` : '',
    params,
  };
}

export async function getGames(
  db: D1Database,
  page: number = 1,
  limit: number = DEFAULT_PAGE_SIZE,
): Promise<PaginatedGames> {
  const safePage = clampPage(page);
  const safeLimit = clampLimit(limit);
  const offset = (safePage - 1) * safeLimit;

  const [rows, totalRow] = await Promise.all([
    db
      .prepare(
        'SELECT * FROM games ORDER BY title COLLATE NOCASE ASC LIMIT ? OFFSET ?',
      )
      .bind(safeLimit, offset)
      .all<Game>(),
    db.prepare('SELECT COUNT(*) AS total FROM games').first<{ total: number }>(),
  ]);

  return {
    results: (rows.results ?? []).map(toPublicGame),
    total: totalRow?.total ?? 0,
    page: safePage,
    limit: safeLimit,
  };
}

export async function getGameBySlug(
  db: D1Database,
  slug: string,
): Promise<PublicGame | null> {
  const row = await db
    .prepare('SELECT * FROM games WHERE slug = ? LIMIT 1')
    .bind(slug)
    .first<Game>();
  return row ? toPublicGame(row) : null;
}

export async function searchGames(
  db: D1Database,
  filters: SearchFilters,
  page: number = 1,
  limit: number = DEFAULT_PAGE_SIZE,
): Promise<PaginatedGames> {
  const safePage = clampPage(page);
  const safeLimit = clampLimit(limit);
  const offset = (safePage - 1) * safeLimit;

  const { where, params } = buildWhere(filters);

  const listSql = `SELECT * FROM games ${where} ORDER BY title COLLATE NOCASE ASC LIMIT ? OFFSET ?`;
  const countSql = `SELECT COUNT(*) AS total FROM games ${where}`;

  const [rows, totalRow] = await Promise.all([
    db
      .prepare(listSql)
      .bind(...params, safeLimit, offset)
      .all<Game>(),
    db
      .prepare(countSql)
      .bind(...params)
      .first<{ total: number }>(),
  ]);

  return {
    results: (rows.results ?? []).map(toPublicGame),
    total: totalRow?.total ?? 0,
    page: safePage,
    limit: safeLimit,
  };
}

/**
 * Map an allowlisted CatalogSortField to its `ORDER BY` SQL expression.
 * Text columns get `COLLATE NOCASE`; `release_year` is numeric.
 */
function sortColumnSql(field: CatalogSortField): string {
  switch (field) {
    case 'release_year':
      return 'release_year';
    case 'title':
      return 'title COLLATE NOCASE';
    case 'system':
      return 'system COLLATE NOCASE';
    case 'genre':
      return 'genre COLLATE NOCASE';
    case 'developer':
      return 'developer COLLATE NOCASE';
    case 'emulator':
      return 'emulator COLLATE NOCASE';
    case 'host_machine':
      return 'host_machine COLLATE NOCASE';
  }
}

/**
 * Build the `ORDER BY <list>` clause for a catalog query.
 * - Grid view: fixed `system, title` ASC (sort/dir ignored).
 * - List view: `<sortCol> <dir>`, with `title ASC` as stable secondary key
 *   (unless `sort=title`, in which case the secondary is redundant).
 */
function buildOrderBy(query: CatalogQuery): string {
  if (query.view === 'grid') {
    return 'ORDER BY system COLLATE NOCASE ASC, title COLLATE NOCASE ASC';
  }
  const field: CatalogSortField = query.sort ?? 'title';
  const dir: CatalogSortDir = query.dir ?? 'asc';
  const dirSql = dir === 'desc' ? 'DESC' : 'ASC';
  const primary = `${sortColumnSql(field)} ${dirSql}`;
  if (field === 'title') {
    return `ORDER BY ${primary}`;
  }
  return `ORDER BY ${primary}, title COLLATE NOCASE ASC`;
}

/**
 * Coerce a raw value to a `CatalogSortField` via the allowlist.
 * Returns `undefined` if the value is not one of the 7 allowed fields,
 * letting callers distinguish "not set" from "fell back".
 */
export function coerceCatalogSort(raw: unknown): CatalogSortField | undefined {
  if (typeof raw !== 'string') return undefined;
  return (CATALOG_SORT_FIELDS as readonly string[]).includes(raw)
    ? (raw as CatalogSortField)
    : undefined;
}

/** Coerce a raw value to a `CatalogSortDir`; default `'asc'`. */
export function coerceCatalogDir(raw: unknown): CatalogSortDir {
  return raw === 'desc' ? 'desc' : 'asc';
}

/** Coerce a raw value to a `CatalogView`; default `'grid'`. */
export function coerceCatalogView(raw: unknown): 'grid' | 'list' {
  return raw === 'list' ? 'list' : 'grid';
}

/**
 * Catalog-page query. Honors filters (system/genre/year), view (grid/list),
 * and (list-view only) sort/dir. Pagination and rom_path stripping match
 * `getGames`/`searchGames`.
 */
export async function getCatalogGames(
  db: D1Database,
  query: CatalogQuery,
): Promise<PaginatedGames> {
  const safePage = clampPage(query.page);
  const safeLimit = clampLimit(query.limit);
  const offset = (safePage - 1) * safeLimit;

  const { where, params } = buildWhere({
    system: query.filters.system,
    genre: query.filters.genre,
    year: query.filters.year,
  });
  const orderBy = buildOrderBy(query);

  const listSql = `SELECT * FROM games ${where} ${orderBy} LIMIT ? OFFSET ?`;
  const countSql = `SELECT COUNT(*) AS total FROM games ${where}`;

  const [rows, totalRow] = await Promise.all([
    db
      .prepare(listSql)
      .bind(...params, safeLimit, offset)
      .all<Game>(),
    db
      .prepare(countSql)
      .bind(...params)
      .first<{ total: number }>(),
  ]);

  return {
    results: (rows.results ?? []).map(toPublicGame),
    total: totalRow?.total ?? 0,
    page: safePage,
    limit: safeLimit,
  };
}

/**
 * Distinct facet values for the catalog filter dropdowns.
 * Three small parallel queries; tiny result sets backed by indexes on
 * `system`, `genre`, and `release_year`. NULLs are excluded.
 */
export async function getCatalogFacets(db: D1Database): Promise<CatalogFacets> {
  const [systemsRes, genresRes, yearsRes] = await Promise.all([
    db
      .prepare(
        'SELECT DISTINCT system FROM games WHERE system IS NOT NULL ORDER BY system COLLATE NOCASE ASC',
      )
      .all<{ system: string }>(),
    db
      .prepare(
        'SELECT DISTINCT genre FROM games WHERE genre IS NOT NULL ORDER BY genre COLLATE NOCASE ASC',
      )
      .all<{ genre: string }>(),
    db
      .prepare(
        'SELECT DISTINCT release_year FROM games WHERE release_year IS NOT NULL ORDER BY release_year DESC',
      )
      .all<{ release_year: number }>(),
  ]);

  return {
    systems: (systemsRes.results ?? []).map((r) => r.system),
    genres: (genresRes.results ?? []).map((r) => r.genre),
    years: (yearsRes.results ?? []).map((r) => r.release_year),
  };
}
