import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import {
  candidateSeasonYears,
  inferOverseas,
  inferRoles,
  parseSquadHtml,
} from '../src/services/iplSync.service.ts';

describe('inferOverseas', () => {
  it('marks Wikipedia Overseas notes and non-India nationalities', () => {
    assert.equal(inferOverseas('New Zealand', 'Overseas'), true);
    assert.equal(inferOverseas('South Africa', ''), true);
    assert.equal(inferOverseas('India', ''), false);
    assert.equal(inferOverseas('India', 'Captain'), false);
    assert.equal(inferOverseas('', ''), false);
  });
});

describe('inferRoles', () => {
  it('does not treat part-time off-break as a specialist bowler', () => {
    const roles = inferRoles(
      'Right-arm off break',
      '',
      'Right-handed',
    );
    assert.ok(roles.includes('batter'));
    assert.equal(roles.includes('bowler'), false);
  });

  it('keeps pace specialists as bowlers', () => {
    const roles = inferRoles(
      'Right-arm medium-fast',
      'Stand-in captain',
      'Right-handed',
    );
    assert.deepEqual(roles, ['bowler']);
  });

  it('treats full captains with pace skill as all-rounders', () => {
    const roles = inferRoles(
      'Right-arm medium-fast',
      'Captain',
      'Right-handed',
    );
    assert.ok(roles.includes('allRounder'));
  });
});

describe('player archetypes file', () => {
  it('includes curated ratings for Rohit Sharma', () => {
    const { readFileSync } = require('node:fs') as typeof import('node:fs');
    const { join } = require('node:path') as typeof import('node:path');
    const raw = JSON.parse(
      readFileSync(
        join(process.cwd(), 'src/catalog/data/ipl_player_archetypes.json'),
        'utf8',
      ),
    ) as Record<string, { batRating: number; roles: string[] }>;
    assert.equal(raw['rohit sharma'].batRating, 90);
    assert.ok(raw['rohit sharma'].roles.includes('batter'));
    assert.ok(raw['jasprit bumrah'].bowlRating >= 90);
  });
});

describe('candidateSeasonYears', () => {
  it('prefers the completed season after mid-year, not empty next-year stubs', () => {
    const december = candidateSeasonYears(new Date(Date.UTC(2026, 11, 17)));
    assert.deepEqual(december.slice(0, 3), [2026, 2027, 2025]);
  });

  it('honors an explicit preferred year first', () => {
    const years = candidateSeasonYears(new Date(Date.UTC(2026, 11, 17)), 2025);
    assert.equal(years[0], 2025);
  });
});

describe('parseSquadHtml', () => {
  it('parses a Wikipedia-style IPL squad table', () => {
    const html = `
      <table class="wikitable">
        <tr>
          <th>S/N</th><th>Name</th><th>Nationality</th>
          <th>Batting style</th><th>Bowling style</th><th>Notes</th>
        </tr>
        <tr>
          <td>45</td><td>Rohit Sharma</td><td>India</td>
          <td>Right-handed</td><td>Right-arm off break</td><td></td>
        </tr>
        <tr>
          <td>18</td><td>Trent Boult</td><td>New Zealand</td>
          <td>Right-handed</td><td>Left-arm medium-fast</td><td>Overseas</td>
        </tr>
        <tr>
          <td>—</td><td>Gone Player</td><td>India</td>
          <td>Right-handed</td><td>N/a</td><td>Withdrawn</td>
        </tr>
      </table>
    `;
    const players = parseSquadHtml(html);
    assert.equal(players.length, 2);
    assert.equal(players[0].name, 'Rohit Sharma');
    assert.equal(players[0].batStyle, 'Right-handed');
    assert.equal(players[1].name, 'Trent Boult');
    assert.match(players[1].notes, /Overseas/i);
  });
});
