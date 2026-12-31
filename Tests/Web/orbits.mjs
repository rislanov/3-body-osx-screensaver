// Run against the actual Pages export, including its little-endian data loader.
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';
import { loadOrbits, position } from '../../web/orbits.js';

test('the demo replays three evenly phased stars on each closed orbit', async t => {
  const root = new URL('../../build/site/', import.meta.url);
  t.mock.method(globalThis, 'fetch', async file => new Response(await readFile(new URL(file, root))));
  const orbits = await loadOrbits();
  assert.equal(orbits.length, 8);
  assert.equal(new Set(orbits.map(o => o.id)).size, orbits.length);
  assert.equal(orbits[0].id, 'dragonfly');

  for (const orbit of orbits) {
    assert.ok(orbit.period > 0 && orbit.width > 0 && orbit.height > 0);
    assert.deepEqual(position(orbit, 0), position(orbit, 1));
    for (let i = 0; i < orbit.samples; i += 16) {
      const phase = i / orbit.samples;
      const [x, y] = position(orbit, phase);
      assert.ok(Math.hypot(x - orbit.points[2 * i], y - orbit.points[2 * i + 1]) < 1e-8);
      // Check between samples too, including the wrap from the last point to the first.
      const u = (i + 15.5) / orbit.samples;
      const stars = [0, 1, 2].map(body => position(orbit, u + body / 3));
      for (const axis of [0, 1]) {
        const center = stars.reduce((sum, p) => sum + p[axis], 0) / 3;
        assert.ok(Math.abs(center) < 1e-6, orbit.id);
      }
    }
  }
});
