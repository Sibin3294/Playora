import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { parseSquadHtml } from '../src/services/iplSync.service.ts';

describe('parseSquadHtml', () => {
  it('parses a Wikipedia-style IPL squad table', () => {
    const html = `
      <table class="wikitable">
        <tr>
          <th>S/N</th><th>Name</th><th>Nationality</th>
          <th>Bowling style</th><th>Notes</th>
        </tr>
        <tr>
          <td>45</td><td>Rohit Sharma</td><td>India</td>
          <td>Right-arm off break</td><td></td>
        </tr>
        <tr>
          <td>18</td><td>Trent Boult</td><td>New Zealand</td>
          <td>Left-arm medium-fast</td><td>Overseas</td>
        </tr>
        <tr>
          <td>—</td><td>Gone Player</td><td>India</td>
          <td>N/a</td><td>Withdrawn</td>
        </tr>
      </table>
    `;
    const players = parseSquadHtml(html);
    assert.equal(players.length, 2);
    assert.equal(players[0].name, 'Rohit Sharma');
    assert.equal(players[1].name, 'Trent Boult');
    assert.match(players[1].notes, /Overseas/i);
  });
});
