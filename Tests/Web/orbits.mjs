// Run against the actual Pages export, including its little-endian data loader.
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import test from 'node:test';
import { loadOrbits, position, project, sampleTrail, scene, trailSize, unitsPerSecond } from '../../build/site/orbits.js';
import { loadNewYear, newYearFrame } from '../../build/site/new-year.js';
import { webgl } from '../../build/site/cinematic.js';

async function gallery(t) {
  const root = new URL('../../build/site/', import.meta.url);
  t.mock.method(globalThis, 'fetch', async file => new Response(await readFile(new URL(file, root))));
  return loadOrbits();
}

test('the demo replays three evenly phased stars on each closed orbit', async t => {
  const orbits = await gallery(t);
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

test('reduced motion reveals the whole orbit without advancing the stars or trails', async t => {
  for (const orbit of await gallery(t)) {
    for (const elapsed of [0, orbit.period / 12]) {
      const args = [orbit, .13, elapsed, 0, 960, 600];
      const progressive = scene(...args);
      const still = scene(...args, { reducedMotion: true });
      assert.deepEqual(still.ranges, [[0, orbit.samples]]);
      assert.notDeepEqual(progressive.ranges, still.ranges);
      assert.deepEqual(still.bodies, progressive.bodies);
      assert.equal(still.firstTrail, progressive.firstTrail);
    }
  }
});

test('the public demo declares a large social card backed by a published PNG', async () => {
  const root = new URL('../../build/site/', import.meta.url);
  const html = await readFile(new URL('index.html', root), 'utf8');
  const image = html.match(/property="og:image" content="([^"]+)"/)?.[1];
  assert.equal(image, 'https://rislanov.github.io/3-body-osx-screensaver/social.png');
  assert.ok(html.includes(`name="twitter:image" content="${image}"`));
  assert.match(html, /name="twitter:card" content="summary_large_image"/);
  const png = await readFile(new URL('social.png', root));
  assert.equal(png.toString('ascii', 1, 4), 'PNG');
  assert.equal(png.readUInt32BE(16), 1200);
  assert.equal(png.readUInt32BE(20), 630);
});

test('the camera matches the seed-42 Dragonfly snapshot in Cinematic mode', async t => {
  assert.equal(typeof webgl, 'function');
  const [orbit] = await gallery(t);
  const frame = scene(orbit, .5682303266525804, 48 * 2 * unitsPerSecond, 48, 960, 600);
  // Bright centers measured in the native 960×600 preview at 48 seconds.
  const centers = [[439, 146], [336, 264], [688, 459]];
  frame.bodies.forEach((point, i) => {
    const [x, y] = project(frame, ...point);
    assert.ok(Math.hypot(x - centers[i][0], y - centers[i][1]) < 1);
  });
  assert.ok(Math.abs(frame.proximity[0] - .43256) < .00001);
  assert.equal(frame.proximity[0], frame.proximity[1]);
  assert.equal(frame.proximity[2], 0);
});

test('three independent 3.24-unit trails meet their stars across the phase boundary', async t => {
  const path = new Float32Array(2 * trailSize);
  for (const orbit of await gallery(t)) {
    const frame = scene(orbit, 0, orbit.period, 0, 390, 600);
    for (let i = 0; i < 3; i++) {
      sampleTrail(frame, i, path);
      const tail = position(orbit, 1 + i / 3 - 3.24 / orbit.period);
      for (let axis = 0; axis < 2; axis++) {
        assert.ok(Math.abs(tail[axis] - path[axis]) < 1e-6);
        assert.ok(Math.abs(frame.bodies[i][axis] - path[path.length - 2 + axis]) < 1e-6);
      }
    }
  }
});

test('the three stars start without history and only trace their own arcs', async t => {
  const points = new Float32Array(trailSize * 2);
  for (const orbit of await gallery(t)) {
    const start = .91;
    const initial = scene(orbit, start, 0, 0, 960, 600);
    assert.deepEqual(initial.ranges, []);
    assert.equal(initial.firstTrail, trailSize - 1);
    const frame = scene(orbit, start, .143, 1, 960, 600);
    assert.ok(frame.firstTrail > 0 && frame.firstTrail < trailSize - 1);
    for (let body = 0; body < 3; body++) {
      sampleTrail(frame, body, points);
      for (let axis = 0; axis < 2; axis++) {
        assert.ok(Math.abs(initial.bodies[body][axis] - points[2 * frame.firstTrail + axis]) < 1e-6);
        assert.ok(Math.abs(frame.bodies[body][axis] - points[points.length - 2 + axis]) < 1e-6);
      }
    }
  }
});

test('completed segments split at the seam and close after one third of a period', async t => {
  for (const orbit of await gallery(t)) {
    const n = orbit.samples;
    const at = elapsed => scene(orbit, (n - 10.5) / n, elapsed, 0, 960, 600).ranges;
    assert.deepEqual(at(orbit.period * 1.25 / n), []);
    assert.deepEqual(at(orbit.period * 16 / n), [
      [n - 10, n], [0, 5], [n / 3 - 10, n / 3 + 5], [2 * n / 3 - 10, 2 * n / 3 + 5],
    ]);
    assert.deepEqual(at(orbit.period / 3), [[0, n]]);
    assert.deepEqual(at(orbit.period), [[0, n]]);
  }
});

test('the exported speed menu uses the native 1× clock and defaults to 5×', async () => {
  const html = await readFile(new URL('../../build/site/index.html', import.meta.url), 'utf8');
  const menu = html.match(/<select id="speed"[^>]*>(.*?)<\/select>/s)[1];
  const choices = Array.from(menu.matchAll(/<option value="(\d+)"( selected)?>(\d+)×/g));
  assert.deepEqual(choices.map(m => [m[1], !!m[2], m[3]]), [
    ['1', false, '1'], ['2', false, '2'], ['5', true, '5'], ['10', false, '10'],
  ]);
  assert.equal(unitsPerSecond, .18);
});

test('New Year uses the native mask and three independent, seamlessly looping tracks', async t => {
  const root = new URL('../../build/site/', import.meta.url);
  const native = file => readFile(new URL('../../' + file, import.meta.url));
  t.mock.method(globalThis, 'fetch', async file => new Response(await readFile(new URL(file, root))));
  // Exercise the same loader as the browser, reading dimensions from the PNG header.
  globalThis.Image = class {
    async decode() {
      const png = await readFile(new URL(this.src, root));
      assert.deepEqual(png, await native('Resources/NewYear.png'));
      this.naturalWidth = png.readUInt32BE(16);
      this.naturalHeight = png.readUInt32BE(20);
    }
  };
  t.after(() => { delete globalThis.Image; });
  const tree = await loadNewYear();
  assert.deepEqual(Buffer.from(tree.data.buffer), await native('Sources/Core/Resources/NewYear.bin'));
  assert.equal(tree.samples, 24000);
  assert.ok(Math.abs(tree.period - 51.45050341983547) < 1e-12);
  const frame = (elapsed, seconds = 0) => newYearFrame(tree, elapsed, seconds, 1080, 1350);
  const start = frame(0);
  assert.deepEqual(Array.from(start.bodies, Math.round), [273, 907, 540, 322, 807, 907]);
  assert.equal(start.scale, 1);
  const loop = frame(tree.period, tree.period / (.18 * 2));
  assert.deepEqual(loop.bodies, start.bodies);
  assert.notDeepEqual(loop.drift, start.drift);
  const half = frame(tree.period * (1 - .5 / tree.samples));
  const last = frame(tree.period * (1 - 1 / tree.samples));
  for (let i = 0; i < 6; i++) {
    assert.ok(Math.abs(half.bodies[i] - (last.bodies[i] + start.bodies[i]) / 2) < .0001);
  }
  for (const [w, h] of [[390, 640], [960, 600]]) {
    const { scale } = newYearFrame(tree, 0, 0, w, h);
    assert.equal(scale, Math.min(w / 1080, h / 1350));
  }
});
