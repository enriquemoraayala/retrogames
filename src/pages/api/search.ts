import type { APIRoute } from 'astro';
import { searchGames } from '../../lib/db';
import type { SearchFilters } from '../../lib/types';
import { DEFAULT_PAGE_SIZE, MAX_PAGE_SIZE } from '../../lib/types';

export const prerender = false;

function parsePositiveInt(value: string | null): number | null {
  if (value === null) return null;
  if (!/^\d+$/.test(value)) return Number.NaN;
  const n = Number.parseInt(value, 10);
  return Number.isFinite(n) ? n : Number.NaN;
}

function jsonError(message: string, status: number): Response {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8' },
  });
}

export const GET: APIRoute = async ({ url, locals }) => {
  const db = locals.runtime?.env?.DB;
  if (!db) {
    return jsonError('Database binding not available', 500);
  }

  const params = url.searchParams;

  const pageRaw = parsePositiveInt(params.get('page'));
  const limitRaw = parsePositiveInt(params.get('limit'));

  if (pageRaw !== null && (Number.isNaN(pageRaw) || pageRaw < 1)) {
    return jsonError('Invalid "page" parameter: must be a positive integer', 400);
  }
  if (
    limitRaw !== null &&
    (Number.isNaN(limitRaw) || limitRaw < 1 || limitRaw > MAX_PAGE_SIZE)
  ) {
    return jsonError(
      `Invalid "limit" parameter: must be an integer between 1 and ${MAX_PAGE_SIZE}`,
      400,
    );
  }

  const page = pageRaw ?? 1;
  const limit = limitRaw ?? DEFAULT_PAGE_SIZE;

  const filters: SearchFilters = {};

  const title = params.get('title');
  if (title !== null && title.trim() !== '') filters.title = title;

  // ?system= replaces v1's ?platform=. The old ?platform= is silently ignored.
  const system = params.get('system');
  if (system !== null && system.trim() !== '') filters.system = system;

  const yearRaw = params.get('year');
  if (yearRaw !== null && yearRaw !== '') {
    if (!/^\d{1,4}$/.test(yearRaw)) {
      return jsonError('Invalid "year" parameter: must be a positive integer', 400);
    }
    filters.year = Number.parseInt(yearRaw, 10);
  }

  const developer = params.get('developer');
  if (developer !== null && developer.trim() !== '') filters.developer = developer;

  const genre = params.get('genre');
  if (genre !== null && genre.trim() !== '') filters.genre = genre;

  const hostMachine = params.get('host_machine');
  if (hostMachine !== null && hostMachine.trim() !== '') {
    filters.host_machine = hostMachine;
  }

  const result = await searchGames(db, filters, page, limit);

  // searchGames() already returns PublicGame[]; rom_path cannot reach this
  // response. No defensive delete required.
  return new Response(JSON.stringify(result), {
    status: 200,
    headers: { 'Content-Type': 'application/json; charset=utf-8' },
  });
};
