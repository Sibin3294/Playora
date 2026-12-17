import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { parseNationalSquadHtml } from '../src/services/nationalSync.service.ts';

describe('parseNationalSquadHtml', () => {
  it('reads role groups and T20I forms from a national current-squad table', () => {
    const html = `
      <table class="wikitable">
        <tr>
          <th>Name</th><th>Batting style</th><th>Bowling style</th>
          <th>Forms</th><th>Last T20I</th>
        </tr>
        <tr><td>Batters</td></tr>
        <tr>
          <td>Rohit Sharma</td><td>Right-handed</td><td>Right-arm off break</td>
          <td>ODI</td><td>2024</td>
        </tr>
        <tr>
          <td>Suryakumar Yadav</td><td>Right-handed</td><td>Right-arm off break</td>
          <td>ODI, T20I</td><td>2026</td>
        </tr>
        <tr><td>Bowlers</td></tr>
        <tr>
          <td>Jasprit Bumrah</td><td>Right-handed</td><td>Right-arm medium-fast</td>
          <td>Test, ODI, T20I</td><td>2026</td>
        </tr>
      </table>
    `;
    const players = parseNationalSquadHtml(html);
    assert.equal(players.length, 3);
    assert.equal(players[0].name, 'Rohit Sharma');
    assert.equal(players[0].group, 'Batters');
    assert.equal(players[1].forms.includes('T20I'), true);
    assert.equal(players[2].group, 'Bowlers');
    assert.equal(players[2].name, 'Jasprit Bumrah');
  });
});
