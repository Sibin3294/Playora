import { existsSync, readFileSync } from 'fs';
import { join } from 'path';
import { AppError } from '../errors/AppError';
import { getIplCatalog } from './catalog.service';

const WIKI_API = 'https://en.wikipedia.org/w/api.php';
const USER_AGENT =
  'PlayoraAdminBot/1.0 (IPL roster sync; https://playora-api.onrender.com)';

type PlayerArchetype = {
  name?: string;
  roles: string[];
  batRating: number;
  bowlRating: number;
  fieldRating: number;
  isOverseas?: boolean;
};

let archetypesByName: Map<string, PlayerArchetype> | null = null;

export function lookupPlayerArchetype(
  name: string,
): PlayerArchetype | undefined {
  return loadPlayerArchetypes().get(normalizeName(name));
}

function loadPlayerArchetypes(): Map<string, PlayerArchetype> {
  if (archetypesByName) return archetypesByName;
  const candidates = [
    join(__dirname, '../catalog/data/ipl_player_archetypes.json'),
    join(process.cwd(), 'src/catalog/data/ipl_player_archetypes.json'),
    join(process.cwd(), 'dist/catalog/data/ipl_player_archetypes.json'),
  ];
  const map = new Map<string, PlayerArchetype>();
  for (const file of candidates) {
    if (!existsSync(file)) continue;
    try {
      const raw = JSON.parse(readFileSync(file, 'utf8')) as Record<
        string,
        PlayerArchetype
      >;
      for (const [key, value] of Object.entries(raw)) {
        if (!value?.roles?.length) continue;
        map.set(normalizeName(key), value);
        if (value.name) map.set(normalizeName(value.name), value);
      }
      break;
    } catch {
      // fall through
    }
  }
  archetypesByName = map;
  return map;
}

/** Franchise map → Wikipedia season page title fragment. */
type Franchise = {
  id: string;
  name: string;
  shortName: string;
  wikiTitle: string;
  wikiTitleFallbacks?: string[];
};

const IPL_FRANCHISES: Franchise[] = [
  {
    id: 'csk',
    name: 'Chennai Super Kings',
    shortName: 'CSK',
    wikiTitle: 'Chennai_Super_Kings',
  },
  {
    id: 'dc',
    name: 'Delhi Capitals',
    shortName: 'DC',
    wikiTitle: 'Delhi_Capitals',
  },
  {
    id: 'gt',
    name: 'Gujarat Titans',
    shortName: 'GT',
    wikiTitle: 'Gujarat_Titans',
  },
  {
    id: 'kkr',
    name: 'Kolkata Knight Riders',
    shortName: 'KKR',
    wikiTitle: 'Kolkata_Knight_Riders',
  },
  {
    id: 'lsg',
    name: 'Lucknow Super Giants',
    shortName: 'LSG',
    wikiTitle: 'Lucknow_Super_Giants',
  },
  {
    id: 'mi',
    name: 'Mumbai Indians',
    shortName: 'MI',
    wikiTitle: 'Mumbai_Indians',
  },
  {
    id: 'pbks',
    name: 'Punjab Kings',
    shortName: 'PBKS',
    wikiTitle: 'Punjab_Kings',
  },
  {
    id: 'rr',
    name: 'Rajasthan Royals',
    shortName: 'RR',
    wikiTitle: 'Rajasthan_Royals',
  },
  {
    id: 'rcb',
    name: 'Royal Challengers Bengaluru',
    shortName: 'RCB',
    wikiTitle: 'Royal_Challengers_Bengaluru',
    wikiTitleFallbacks: ['Royal_Challengers_Bangalore'],
  },
  {
    id: 'srh',
    name: 'Sunrisers Hyderabad',
    shortName: 'SRH',
    wikiTitle: 'Sunrisers_Hyderabad',
  },
];

type ExistingPlayer = {
  id?: string;
  name?: string;
  teamId?: string;
  roles?: string[];
  batRating?: number;
  bowlRating?: number;
  fieldRating?: number;
  isOverseas?: boolean;
};

type ExistingTeam = {
  id?: string;
  name?: string;
  shortName?: string;
  players?: ExistingPlayer[];
};

export type SyncedIplPlayer = {
  id: string;
  name: string;
  teamId: string;
  roles: string[];
  batRating: number;
  bowlRating: number;
  fieldRating: number;
  isOverseas: boolean;
};

export type SyncedIplTeam = {
  id: string;
  name: string;
  shortName: string;
  players: SyncedIplPlayer[];
};

export type IplSyncResult = {
  source: 'wikipedia';
  seasonYear: number;
  attribution: string;
  teams: SyncedIplTeam[];
  summary: {
    teams: number;
    players: number;
    keptRatings: number;
    newPlayers: number;
  };
};

function sleep(ms: number) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function stripTags(html: string): string {
  return html
    .replace(/<br\s*\/?>/gi, ' ')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&nbsp;/gi, ' ')
    .replace(/&#0?160;/g, ' ')
    .replace(/&amp;/g, '&')
    .replace(/&#0?39;/g, "'")
    .replace(/&quot;/g, '"')
    .replace(/\s+/g, ' ')
    .trim();
}

export function normalizeName(name: string): string {
  return name
    .toLowerCase()
    .normalize('NFKD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-z0-9\s]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function slugify(name: string): string {
  return normalizeName(name).replace(/\s+/g, '_');
}

function cleanStyle(value: string): string {
  return value
    .toLowerCase()
    .replace(/—|–/g, ' ')
    .replace(/\bn\/?a\b/g, ' ')
    .replace(/[^a-z0-9\s-]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function isEmptyStyle(value: string): boolean {
  return !value || value === '-' || value === '–';
}

/**
 * Wikipedia lists a bowling style for most batters (e.g. Rohit "off break").
 * Do not treat part-time spin as a specialist bowling role.
 */
export function inferRoles(
  bowlStyle: string,
  notes: string,
  batStyle = '',
): string[] {
  const notesLower = notes.toLowerCase();
  if (/wicket|keeper|\bwk\b/.test(notesLower)) {
    return ['wicketKeeper', 'batter', 'opener'];
  }
  if (/all[\s-]?round/.test(notesLower)) {
    return ['allRounder', 'middleOrder'];
  }

  const bowl = cleanStyle(bowlStyle);
  const bat = cleanStyle(batStyle);
  const noBowl = isEmptyStyle(bowl);
  const partTimeSpin =
    /off\s*break|leg\s*break|legbreak|offbreak/.test(bowl) &&
    !/fast|medium|pace|seam/.test(bowl);
  const specialistSpin =
    /orthodox|unorthodox|wrist|chinaman|googly/.test(bowl) && !partTimeSpin;
  const pace = /fast|medium|pace|seam/.test(bowl);
  const fullCaptain =
    /\bcaptain\b/.test(notesLower) &&
    !/stand[\s-]?in|acting|vice[\s-]?captain/.test(notesLower);

  if (noBowl) {
    return bat
      ? ['batter', 'opener', 'middleOrder']
      : ['batter', 'middleOrder'];
  }

  // Part-time spin listed on batting stars (Rohit, Kohli, etc.).
  if (partTimeSpin) {
    return ['batter', 'opener', 'middleOrder'];
  }

  // Franchise captains with a pace skill are usually batting all-rounders.
  if (fullCaptain && pace) {
    return ['allRounder', 'middleOrder'];
  }

  if (specialistSpin || pace) {
    return ['bowler'];
  }

  return ['batter', 'middleOrder'];
}

export function defaultRatings(roles: string[]): {
  batRating: number;
  bowlRating: number;
  fieldRating: number;
} {
  if (roles.includes('allRounder')) {
    return { batRating: 72, bowlRating: 72, fieldRating: 74 };
  }
  if (roles.includes('bowler')) {
    return { batRating: 38, bowlRating: 78, fieldRating: 70 };
  }
  if (roles.includes('wicketKeeper')) {
    return { batRating: 74, bowlRating: 12, fieldRating: 84 };
  }
  return { batRating: 76, bowlRating: 18, fieldRating: 74 };
}

async function wikiGet(params: Record<string, string>): Promise<unknown> {
  const url = new URL(WIKI_API);
  for (const [key, value] of Object.entries(params)) {
    url.searchParams.set(key, value);
  }
  url.searchParams.set('format', 'json');
  url.searchParams.set('origin', '*');

  let lastError: unknown;
  for (let attempt = 0; attempt < 4; attempt += 1) {
    try {
      const response = await fetch(url, {
        headers: {
          'User-Agent': USER_AGENT,
          Accept: 'application/json',
        },
      });
      if (response.status === 429 || response.status >= 500) {
        await sleep(700 * (attempt + 1));
        continue;
      }
      if (!response.ok) {
        throw new AppError(
          502,
          `Wikipedia request failed (${response.status}).`,
        );
      }
      return await response.json();
    } catch (error) {
      lastError = error;
      await sleep(500 * (attempt + 1));
    }
  }
  if (lastError instanceof AppError) throw lastError;
  throw new AppError(502, 'Wikipedia is unreachable right now.');
}

/**
 * True only when the season page has a Squad section with a real player table.
 * Empty stubs (e.g. next-year pages with 0 sections) must not win auto-detect.
 */
async function seasonHasUsableSquad(year: number): Promise<boolean> {
  const title = `${year}_Mumbai_Indians_season`;
  const sectionsData = (await wikiGet({
    action: 'parse',
    page: title,
    prop: 'sections',
  })) as {
    error?: { code?: string };
    parse?: { sections?: Array<{ index: string; line: string }> };
  };
  if (sectionsData.error || !sectionsData.parse) return false;

  const sectionIndex = findSquadSectionIndex(
    sectionsData.parse.sections ?? [],
  );
  if (!sectionIndex) return false;

  await sleep(200);
  const textData = (await wikiGet({
    action: 'parse',
    page: title,
    prop: 'text',
    section: sectionIndex,
  })) as {
    error?: { info?: string };
    parse?: { text?: { ['*']?: string } };
  };
  if (textData.error || !textData.parse?.text?.['*']) return false;

  const players = parseSquadHtml(textData.parse.text['*']);
  return players.length >= 8;
}

/** Prefer the latest season that actually has a published squad table. */
export function candidateSeasonYears(
  now = new Date(),
  preferred?: number,
): number[] {
  const year = now.getUTCFullYear();
  const month = now.getUTCMonth() + 1; // 1–12
  // IPL usually Mar–May. After June, current calendar year is the completed season.
  // Jan–Feb: prefer last year until next squad pages fill in.
  const defaults =
    month >= 6
      ? [year, year + 1, year - 1, year - 2]
      : month >= 3
        ? [year, year - 1, year + 1, year - 2]
        : [year - 1, year, year + 1, year - 2];

  const ordered = preferred
    ? [preferred, preferred - 1, preferred + 1, ...defaults]
    : defaults;
  return [...new Set(ordered)];
}

async function resolveSeasonYear(preferred?: number): Promise<number> {
  const candidates = candidateSeasonYears(new Date(), preferred);

  for (const year of candidates) {
    if (await seasonHasUsableSquad(year)) {
      return year;
    }
    await sleep(250);
  }
  throw new AppError(
    404,
    'No recent IPL season squad pages found on Wikipedia.',
  );
}

function findSquadSectionIndex(
  sections: Array<{ index: string; line: string }>,
): string | null {
  const exact = sections.find((s) => s.line.trim().toLowerCase() === 'squad');
  if (exact) return exact.index;
  const fuzzy = sections.find((s) => /squad|players/i.test(s.line));
  return fuzzy?.index ?? null;
}

type ParsedSquadPlayer = {
  name: string;
  nationality: string;
  batStyle: string;
  bowlStyle: string;
  notes: string;
};

/** Exported for unit tests. */
export function parseSquadHtml(html: string): ParsedSquadPlayer[] {
  const tableMatch = html.match(
    /<table[^>]*class="[^"]*wikitable[^"]*"[^>]*>([\s\S]*?)<\/table>/i,
  );
  if (!tableMatch) return [];

  const rows = [...tableMatch[1].matchAll(/<tr[^>]*>([\s\S]*?)<\/tr>/gi)];
  if (rows.length < 2) return [];

  const headerCells = [
    ...rows[0][1].matchAll(/<t[hd][^>]*>([\s\S]*?)<\/t[hd]>/gi),
  ].map((m) => stripTags(m[1]).toLowerCase());

  const nameIdx = headerCells.findIndex((h) => h.includes('name'));
  const natIdx = headerCells.findIndex((h) => h.includes('national'));
  const batIdx = headerCells.findIndex((h) => h.includes('batting'));
  const bowlIdx = headerCells.findIndex((h) => h.includes('bowling'));
  const notesIdx = headerCells.findIndex((h) => h.includes('note'));

  if (nameIdx < 0) return [];

  const players: ParsedSquadPlayer[] = [];

  for (const row of rows.slice(1)) {
    const cells = [...row[1].matchAll(/<t[hd][^>]*>([\s\S]*?)<\/t[hd]>/gi)].map(
      (m) => stripTags(m[1]),
    );
    const name = cells[nameIdx] ?? '';
    if (!name || /^s\/n$/i.test(name)) continue;

    const notes = notesIdx >= 0 ? cells[notesIdx] ?? '' : '';
    if (/withdrawn/i.test(notes)) continue;

    players.push({
      name: name.replace(/\s*†\s*$/, '').trim(),
      nationality: natIdx >= 0 ? cells[natIdx] ?? '' : '',
      batStyle: batIdx >= 0 ? cells[batIdx] ?? '' : '',
      bowlStyle: bowlIdx >= 0 ? cells[bowlIdx] ?? '' : '',
      notes,
    });
  }

  return players;
}

async function fetchFranchiseSquad(
  year: number,
  franchise: Franchise,
): Promise<ParsedSquadPlayer[]> {
  const titleCandidates = [
    franchise.wikiTitle,
    ...(franchise.wikiTitleFallbacks ?? []),
  ].map((slug) => `${year}_${slug}_season`);

  let lastMissing = titleCandidates[0];
  for (const title of titleCandidates) {
    lastMissing = title;
    const sectionsData = (await wikiGet({
      action: 'parse',
      page: title,
      prop: 'sections',
    })) as {
      error?: { code?: string; info?: string };
      parse?: { sections?: Array<{ index: string; line: string }> };
    };

    if (sectionsData.error) {
      await sleep(250);
      continue;
    }

    const sectionIndex = findSquadSectionIndex(
      sectionsData.parse?.sections ?? [],
    );
    if (!sectionIndex) {
      throw new AppError(502, `No Squad section on ${title.replace(/_/g, ' ')}`);
    }

    await sleep(350);

    const textData = (await wikiGet({
      action: 'parse',
      page: title,
      prop: 'text',
      section: sectionIndex,
    })) as {
      error?: { info?: string };
      parse?: { text?: { ['*']?: string } };
    };

    if (textData.error || !textData.parse?.text?.['*']) {
      throw new AppError(
        502,
        `Could not read squad for ${franchise.shortName}.`,
      );
    }

    return parseSquadHtml(textData.parse.text['*']);
  }

  throw new AppError(
    502,
    `Wikipedia page missing: ${lastMissing.replace(/_/g, ' ')}`,
  );
}

/** Domestic = India. Prefer Wikipedia "Overseas" notes; never trust stale catalog flags. */
export function inferOverseas(nationality: string, notes: string): boolean {
  if (/overseas/i.test(notes)) return true;
  const nat = normalizeName(nationality);
  if (!nat) return false;
  if (nat === 'india' || /(^|\s)india(\s|$)/.test(nat)) return false;
  return true;
}

function sameRoleSet(a: unknown, b: string[]): boolean {
  if (!Array.isArray(a) || a.length === 0) return false;
  const left = [...a.map(String)].sort().join('|');
  const right = [...b].sort().join('|');
  return left === right;
}

function mergePlayer(
  teamId: string,
  raw: ParsedSquadPlayer,
  existingByName: Map<string, ExistingPlayer>,
  counters: { keptRatings: number; newPlayers: number },
): SyncedIplPlayer {
  const existing = existingByName.get(normalizeName(raw.name));
  const archetype = loadPlayerArchetypes().get(normalizeName(raw.name));
  const inferredRoles = inferRoles(raw.bowlStyle, raw.notes, raw.batStyle);
  const roles =
    archetype?.roles?.length && archetype.roles.length > 0
      ? archetype.roles.map(String)
      : inferredRoles;
  const defaults = archetype
    ? {
        batRating: Number(archetype.batRating),
        bowlRating: Number(archetype.bowlRating),
        fieldRating: Number(archetype.fieldRating),
      }
    : defaultRatings(roles);
  // Wikipedia nationality/notes win for current-season overseas status.
  const isOverseas = inferOverseas(raw.nationality, raw.notes);

  // Prefer curated archetypes; otherwise keep catalog ratings only if roles match.
  const keepRatings = Boolean(
    !archetype && existing && sameRoleSet(existing.roles, roles),
  );

  if (archetype || keepRatings) counters.keptRatings += 1;
  else counters.newPlayers += 1;

  return {
    id: existing?.id || `${teamId}_${slugify(raw.name)}`,
    name: raw.name,
    teamId,
    roles,
    batRating: keepRatings
      ? Number(existing?.batRating ?? defaults.batRating)
      : defaults.batRating,
    bowlRating: keepRatings
      ? Number(existing?.bowlRating ?? defaults.bowlRating)
      : defaults.bowlRating,
    fieldRating: keepRatings
      ? Number(existing?.fieldRating ?? defaults.fieldRating)
      : defaults.fieldRating,
    isOverseas,
  };
}

/**
 * Pulls IPL squads from Wikipedia season pages (free, no API key).
 * Keeps existing Playora ratings when a player name already exists.
 * Does NOT publish — caller/admin reviews then Publishes.
 */
export async function syncIplTeamsFromWikipedia(options?: {
  seasonYear?: number;
}): Promise<IplSyncResult> {
  const seasonYear = await resolveSeasonYear(options?.seasonYear);
  const existingTeams = (getIplCatalog().teams as ExistingTeam[]) ?? [];
  const existingByTeam = new Map(
    existingTeams.map((team) => [String(team.id), team]),
  );

  const counters = { keptRatings: 0, newPlayers: 0 };
  const teams: SyncedIplTeam[] = [];

  for (const franchise of IPL_FRANCHISES) {
    const rawPlayers = await fetchFranchiseSquad(seasonYear, franchise);
    const existingPlayers = existingByTeam.get(franchise.id)?.players ?? [];
    const existingByName = new Map(
      existingPlayers
        .filter((p) => p.name)
        .map((p) => [normalizeName(String(p.name)), p]),
    );

    const players = rawPlayers.map((raw) =>
      mergePlayer(franchise.id, raw, existingByName, counters),
    );

    teams.push({
      id: franchise.id,
      name: franchise.name,
      shortName: franchise.shortName,
      players,
    });

    await sleep(400);
  }

  const playerCount = teams.reduce((sum, team) => sum + team.players.length, 0);
  if (playerCount < 50) {
    throw new AppError(
      502,
      `Wikipedia sync returned too few players (${playerCount}). Try again later.`,
    );
  }

  return {
    source: 'wikipedia',
    seasonYear,
    attribution:
      'Squad data © Wikipedia contributors (CC BY-SA). Ratings are Playora game values.',
    teams,
    summary: {
      teams: teams.length,
      players: playerCount,
      keptRatings: counters.keptRatings,
      newPlayers: counters.newPlayers,
    },
  };
}
