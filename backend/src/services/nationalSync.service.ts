import { AppError } from '../errors/AppError';
import { getNationalTeams } from './catalog.service';
import {
  defaultRatings,
  inferRoles,
  lookupPlayerArchetype,
  normalizeName,
} from './iplSync.service';

const WIKI_API = 'https://en.wikipedia.org/w/api.php';
const USER_AGENT =
  'PlayoraAdminBot/1.0 (national roster sync; https://playora-api.onrender.com)';

/** Max players kept per national side for Playora exhibition drafts. */
const MAX_PLAYERS_PER_TEAM = 16;

type Nation = {
  id: string;
  name: string;
  shortName: string;
  wikiTitle: string;
  wikiTitleFallbacks?: string[];
};

const NATIONAL_SIDES: Nation[] = [
  {
    id: 'ind',
    name: 'India',
    shortName: 'IND',
    wikiTitle: 'India_national_cricket_team',
  },
  {
    id: 'aus',
    name: 'Australia',
    shortName: 'AUS',
    wikiTitle: 'Australia_national_cricket_team',
  },
  {
    id: 'eng',
    name: 'England',
    shortName: 'ENG',
    wikiTitle: 'England_cricket_team',
    wikiTitleFallbacks: ['England_national_cricket_team'],
  },
  {
    id: 'nz',
    name: 'New Zealand',
    shortName: 'NZ',
    wikiTitle: 'New_Zealand_national_cricket_team',
  },
  {
    id: 'sa',
    name: 'South Africa',
    shortName: 'SA',
    wikiTitle: 'South_Africa_national_cricket_team',
  },
  {
    id: 'pak',
    name: 'Pakistan',
    shortName: 'PAK',
    wikiTitle: 'Pakistan_national_cricket_team',
  },
];

type ExistingPlayer = {
  id?: string;
  name?: string;
  roles?: string[];
  batRating?: number;
  bowlRating?: number;
  fieldRating?: number;
};

type ExistingTeam = {
  id?: string;
  players?: ExistingPlayer[];
};

export type SyncedNationalPlayer = {
  id: string;
  name: string;
  teamId: string;
  roles: string[];
  batRating: number;
  bowlRating: number;
  fieldRating: number;
  isOverseas: false;
};

export type SyncedNationalTeam = {
  id: string;
  name: string;
  shortName: string;
  players: SyncedNationalPlayer[];
};

export type NationalSyncResult = {
  source: 'wikipedia';
  attribution: string;
  teams: SyncedNationalTeam[];
  summary: {
    teams: number;
    players: number;
    withArchetypes: number;
    inferred: number;
  };
};

type ParsedNationalPlayer = {
  name: string;
  batStyle: string;
  bowlStyle: string;
  forms: string;
  group: string;
  lastT20i: string;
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

function slugify(name: string): string {
  return normalizeName(name).replace(/\s+/g, '_');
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
        await sleep(900 * (attempt + 1));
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
      await sleep(600 * (attempt + 1));
    }
  }
  if (lastError instanceof AppError) throw lastError;
  throw new AppError(502, 'Wikipedia is unreachable right now.');
}

function findSquadSectionIndex(
  sections: Array<{ index: string; line: string }>,
): string | null {
  const preferred = sections.find((s) => {
    const line = s.line.trim().toLowerCase();
    return line === 'current squad' || line === 'squad';
  });
  if (preferred) return preferred.index;
  const fuzzy = sections.find((s) => /current squad|squad/i.test(s.line));
  return fuzzy?.index ?? null;
}

function rolesFromGroup(
  group: string,
  batStyle: string,
  bowlStyle: string,
): string[] {
  const g = group.toLowerCase();
  if (/wicket/.test(g)) return ['wicketKeeper', 'batter', 'opener'];
  if (/all[\s-]?round/.test(g)) return ['allRounder', 'middleOrder'];
  if (/bowl/.test(g)) return ['bowler'];
  if (/bat/.test(g)) return ['batter', 'opener', 'middleOrder'];
  return inferRoles(bowlStyle, '', batStyle);
}

function isGroupLabel(text: string): boolean {
  return /^(batters?|all[\s-]?rounders?|wicket[-\s]?keeper.*|bowlers?)$/i.test(
    text.trim(),
  );
}

function playsT20(forms: string): boolean {
  return /t20/i.test(forms);
}

/** Exported for unit tests. */
export function parseNationalSquadHtml(html: string): ParsedNationalPlayer[] {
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
  const batIdx = headerCells.findIndex(
    (h) => h.includes('batting') || h === 'batting',
  );
  const bowlIdx = headerCells.findIndex(
    (h) => h.includes('bowling') || h === 'bowling',
  );
  const formsIdx = headerCells.findIndex(
    (h) => h.includes('form') || h.includes('format'),
  );
  const lastT20Idx = headerCells.findIndex((h) =>
    h.includes('last t20') || h.includes('last t20i'),
  );

  if (nameIdx < 0) return [];

  const players: ParsedNationalPlayer[] = [];
  let group = 'Batters';

  for (const row of rows.slice(1)) {
    const cells = [...row[1].matchAll(/<t[hd][^>]*>([\s\S]*?)<\/t[hd]>/gi)].map(
      (m) => stripTags(m[1]),
    );
    if (cells.length === 0) continue;

    const only = cells.filter((c) => c.trim().length > 0);
    if (only.length === 1 && isGroupLabel(only[0])) {
      group = only[0];
      continue;
    }

    const name = (cells[nameIdx] ?? '').replace(/\s*†\s*$/, '').trim();
    if (!name || isGroupLabel(name) || /^s\/n$/i.test(name)) continue;

    const forms = formsIdx >= 0 ? cells[formsIdx] ?? '' : '';
    players.push({
      name,
      batStyle: batIdx >= 0 ? cells[batIdx] ?? '' : '',
      bowlStyle: bowlIdx >= 0 ? cells[bowlIdx] ?? '' : '',
      forms,
      group,
      lastT20i: lastT20Idx >= 0 ? cells[lastT20Idx] ?? '' : '',
    });
  }

  return players;
}

function lastT20Score(value: string): number {
  const year = Number((value.match(/(20\d{2})/) ?? [])[1] ?? 0);
  return Number.isFinite(year) ? year : 0;
}

async function fetchNationSquad(
  nation: Nation,
): Promise<ParsedNationalPlayer[]> {
  const titles = [nation.wikiTitle, ...(nation.wikiTitleFallbacks ?? [])];
  let lastMissing = titles[0];

  for (const title of titles) {
    lastMissing = title;
    const sectionsData = (await wikiGet({
      action: 'parse',
      page: title,
      prop: 'sections',
    })) as {
      error?: { code?: string };
      parse?: { sections?: Array<{ index: string; line: string }> };
    };
    if (sectionsData.error) {
      await sleep(350);
      continue;
    }

    const sectionIndex = findSquadSectionIndex(
      sectionsData.parse?.sections ?? [],
    );
    if (!sectionIndex) {
      throw new AppError(
        502,
        `No Current squad section on ${title.replace(/_/g, ' ')}`,
      );
    }

    await sleep(400);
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
      throw new AppError(502, `Could not read squad for ${nation.shortName}.`);
    }

    return parseNationalSquadHtml(textData.parse.text['*']);
  }

  throw new AppError(
    502,
    `Wikipedia page missing: ${lastMissing.replace(/_/g, ' ')}`,
  );
}

function pickT20Squad(rawPlayers: ParsedNationalPlayer[]): ParsedNationalPlayer[] {
  const t20 = rawPlayers.filter((p) => playsT20(p.forms));
  const pool = t20.length >= 8 ? t20 : rawPlayers;
  const ranked = [...pool].sort((a, b) => {
    const aArch = lookupPlayerArchetype(a.name) ? 1 : 0;
    const bArch = lookupPlayerArchetype(b.name) ? 1 : 0;
    if (aArch !== bArch) return bArch - aArch;
    return lastT20Score(b.lastT20i) - lastT20Score(a.lastT20i);
  });
  return ranked.slice(0, MAX_PLAYERS_PER_TEAM);
}

function buildPlayer(
  teamId: string,
  raw: ParsedNationalPlayer,
  existingByName: Map<string, ExistingPlayer>,
  counters: { withArchetypes: number; inferred: number },
): SyncedNationalPlayer {
  const existing = existingByName.get(normalizeName(raw.name));
  const archetype = lookupPlayerArchetype(raw.name);
  const roles = archetype?.roles?.length
    ? archetype.roles.map(String)
    : rolesFromGroup(raw.group, raw.batStyle, raw.bowlStyle);
  const ratings = archetype
    ? {
        batRating: Number(archetype.batRating),
        bowlRating: Number(archetype.bowlRating),
        fieldRating: Number(archetype.fieldRating),
      }
    : defaultRatings(roles);

  if (archetype) counters.withArchetypes += 1;
  else counters.inferred += 1;

  return {
    id: existing?.id || `${teamId}_${slugify(raw.name)}`,
    name: raw.name,
    teamId,
    roles,
    batRating: ratings.batRating,
    bowlRating: ratings.bowlRating,
    fieldRating: ratings.fieldRating,
    isOverseas: false,
  };
}

/**
 * Pulls national T20-capable squads from Wikipedia "Current squad" tables.
 * Does NOT publish — admin reviews then Publishes.
 */
export async function syncNationalTeamsFromWikipedia(): Promise<NationalSyncResult> {
  const existingTeams = (getNationalTeams() as ExistingTeam[]) ?? [];
  const existingByTeam = new Map(
    existingTeams.map((team) => [String(team.id), team]),
  );

  const counters = { withArchetypes: 0, inferred: 0 };
  const teams: SyncedNationalTeam[] = [];

  for (const nation of NATIONAL_SIDES) {
    const rawPlayers = await fetchNationSquad(nation);
    const selected = pickT20Squad(rawPlayers);
    const existingPlayers = existingByTeam.get(nation.id)?.players ?? [];
    const existingByName = new Map(
      existingPlayers
        .filter((p) => p.name)
        .map((p) => [normalizeName(String(p.name)), p]),
    );

    const players = selected.map((raw) =>
      buildPlayer(nation.id, raw, existingByName, counters),
    );

    teams.push({
      id: nation.id,
      name: nation.name,
      shortName: nation.shortName,
      players,
    });

    await sleep(500);
  }

  const playerCount = teams.reduce((sum, team) => sum + team.players.length, 0);
  if (playerCount < 40) {
    throw new AppError(
      502,
      `National sync returned too few players (${playerCount}). Try again later.`,
    );
  }

  return {
    source: 'wikipedia',
    attribution:
      'Squad data © Wikipedia contributors (CC BY-SA). Ratings are Playora game values.',
    teams,
    summary: {
      teams: teams.length,
      players: playerCount,
      withArchetypes: counters.withArchetypes,
      inferred: counters.inferred,
    },
  };
}
