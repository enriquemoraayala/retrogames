// Full row shape as stored in D1. Includes server-side-only fields.
export interface Game {
  id: number;
  slug: string;
  title: string;
  system: string;
  release_year: number;
  genre: string;
  developer: string | null;
  description: string | null;
  cover_url: string | null;
  emulator: string | null;
  /**
   * Filesystem path to the ROM. **Server-side only.**
   * MUST be stripped before sending data to the client (HTML or JSON).
   * Use `toPublicGame()` from `./db.ts`.
   */
  rom_path: string | null;
  /**
   * Physical device the owner plays this game on (e.g. "Steam Deck",
   * "PC del salón"). Distinct from `system` (original console) and
   * `emulator` (runtime program). Public — surfaced on detail and search.
   */
  host_machine: string | null;
  created_at: string;
}

// Sanitised shape suitable for any public response.
// Compile-time guarantee that `rom_path` cannot leak.
export type PublicGame = Omit<Game, 'rom_path'>;

export interface SearchFilters {
  title?: string;
  system?: string;
  /** Filters on the `release_year` column. */
  year?: number;
  developer?: string;
  genre?: string;
  /** Exact match on `host_machine` (e.g. "Steam Deck"). */
  host_machine?: string;
}

export interface PaginatedGames {
  results: PublicGame[];
  total: number;
  page: number;
  limit: number;
}

/** Catalog rendering modes. */
export type CatalogView = 'grid' | 'list';

/**
 * Allowlisted sort fields for the catalog list view. Validated server-side
 * against this exact union; any other value falls back to `'title'`. This
 * is the ONLY way a column name reaches the SQL `ORDER BY` clause (column
 * names cannot be bound as parameters).
 */
export type CatalogSortField =
  | 'title'
  | 'system'
  | 'genre'
  | 'release_year'
  | 'developer'
  | 'emulator'
  | 'host_machine';

export type CatalogSortDir = 'asc' | 'desc';

/** DISTINCT facet values used to populate the catalog filter dropdowns. */
export interface CatalogFacets {
  systems: string[];
  genres: string[];
  years: number[];
}

/** Catalog-page query: filters + view + sort + page. */
export interface CatalogQuery {
  filters: {
    system?: string;
    genre?: string;
    year?: number;
  };
  view: CatalogView;
  /** List-view only; ignored when `view === 'grid'`. */
  sort?: CatalogSortField;
  /** List-view only; ignored when `view === 'grid'`. */
  dir?: CatalogSortDir;
  page: number;
  limit: number;
}

export const DEFAULT_PAGE_SIZE = 20;
export const MAX_PAGE_SIZE = 100;

export const CATALOG_SORT_FIELDS: readonly CatalogSortField[] = [
  'title',
  'system',
  'genre',
  'release_year',
  'developer',
  'emulator',
  'host_machine',
] as const;
