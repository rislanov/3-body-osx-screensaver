// The binary holds a single path per orbit. Equal time steps matter at close passes.
export async function loadOrbits() {
  async function get(url) {
    const response = await fetch(url);
    if (!response.ok) throw new Error(`HTTP ${response.status}: ${url}`);
    return response;
  }
  const { file, samples, orbits } = await (await get('./orbits.json')).json();
  const data = new DataView(await (await get(file)).arrayBuffer());
  if (data.byteLength !== samples * orbits.length * 8) throw new Error('Incomplete paths');
  return orbits.map((entry, index) => {
    let width = 0, height = 0, extentX = 0, extentY = 0;
    const points = new Float32Array(samples * 2);
    for (let i = 0; i < samples; i++) {
      const offset = (index * samples + i) * 8;
      const x = points[2 * i] = data.getFloat32(offset, true);
      const y = points[2 * i + 1] = data.getFloat32(offset + 4, true);
      width = Math.max(width, Math.abs(x));
      height = Math.max(height, Math.abs(y));
      // Orbit.swift uses z = -y. Allow for the full camera excursion.
      const factor = 1.48 / (1 - (.035 - y) * .06 - .42 * .03);
      extentX = Math.max(extentX, (Math.abs(x) + .055) * factor);
      extentY = Math.max(extentY, (Math.abs(y) + .035) * factor);
    }
    return { ...entry, points, samples, width, height, extentX, extentY };
  });
}

// Periodic Catmull–Rom interpolation, matching Orbit.positions(at:).
export function position({ points, samples }, phase, out = [], offset = 0) {
  const index = (phase % 1) * samples;
  const i = Math.floor(index), t = index - i;
  function interpolate(axis) {
    const at = k => points[2 * ((i + k + samples) % samples) + axis];
    const a = at(-1), b = at(0), c = at(1), d = at(2);
    const first = (c - a) / 2, last = (d - b) / 2;
    return b + t * (first + t * (3 * (c - b) - 2 * first - last + t * (first + last - 2 * (c - b))));
  }
  out[offset] = interpolate(0);
  out[offset + 1] = interpolate(1);
  return out;
}

// Linear RGB from Renderer.swift, using the seed-42 palette.
export const palette = [[.04, .76, 1], [.92, .20, .78], [1, .52, .34]];
export const unitsPerSecond = .18; // Scene.unitsPerSecond
const history = 18 * unitsPerSecond;
const steps = 648; // 12 physics ticks between samples, at 2400 Hz
export const trailSize = steps + 1;

// Half-open ranges of completed segments, as in Scene.guideSegments. A range
// ending at n includes the duplicated vertex at the seam of the closed strip.
function guideSegments({ samples: n, period }, start, elapsed) {
  if (elapsed >= period / 3) return [[0, n]];
  const first = Math.ceil(start * n);
  const length = Math.floor((start + elapsed / period) * n) - first;
  if (length <= 0) return [];
  const ranges = [];
  for (let body = 0; body < 3; body++) {
    const from = (first + body * (n / 3)) % n;
    const end = from + length;
    ranges.push([from, Math.min(end, n)]);
    if (end > n) ranges.push([0, end - n]);
  }
  return ranges;
}

export function scene(orbit, start, elapsed, seconds, width, height, { reducedMotion = false } = {}) {
  const phase = (start + elapsed / orbit.period) % 1;
  const ranges = reducedMotion ? [[0, orbit.samples]] : guideSegments(orbit, start, elapsed);
  const fit = Math.max(orbit.extentX / (.85 * width / height), orbit.extentY * .98 / .82);
  const scale = fit * (1 + .02 * Math.sin(seconds * Math.PI / 30));
  const x = .055 * Math.sin(phase * 2 * Math.PI);
  const z = .035 * Math.cos(phase * 2 * Math.PI);
  const bodies = [0, 1, 2].map(i => position(orbit, phase + i / 3));
  const proximity = bodies.map(([x, y], i) => {
    const distance = j => Math.hypot(x - bodies[j][0], y - bodies[j][1]);
    const nearest = Math.min(distance((i + 1) % 3), distance((i + 2) % 3));
    const t = Math.max(0, Math.min(1, (nearest - .32) / .96));
    return 1 - t * t * (3 - 2 * t);
  });
  // Right-align the history so the newest vertex always has age 1.
  const firstTrail = steps - Math.min(steps, Math.ceil(elapsed * steps / history));
  return { orbit, phase, elapsed, ranges, firstTrail, width, height, x, z, scale, bodies, proximity, opacity: 1 };
}

// A rolling window of the periodic curve, including a sample exactly at the star.
// Infinity has trails longer than a third of a period, so keep all three separate.
export function sampleTrail({ orbit, phase, elapsed, firstTrail }, body, points) {
  const head = phase + body / 3;
  for (let i = firstTrail; i <= steps; i++) {
    const lookback = Math.min(elapsed, (1 - i / steps) * history);
    position(orbit, head - lookback / orbit.period, points, i * 2);
  }
}

export function drawIcon(ctx, orbit, phase, tint) {
  const { width, height } = ctx.canvas;
  const scale = Math.min(width / orbit.width, height / orbit.height) * .41;
  ctx.save();
  ctx.translate(width / 2, height / 2);
  ctx.scale(scale, -scale);
  ctx.lineWidth = 2 / scale;
  ctx.lineJoin = 'round';
  ctx.strokeStyle = tint;
  ctx.globalAlpha = .85;
  ctx.beginPath();
  for (let i = 0; i < orbit.points.length; i += 12) ctx.lineTo(orbit.points[i], orbit.points[i + 1]);
  ctx.closePath();
  ctx.stroke();
  ctx.globalAlpha = 1;
  ctx.shadowColor = tint;
  ctx.shadowBlur = 5;
  ctx.fillStyle = 'white';
  for (let i = 0; i < 3; i++) {
    const [x, y] = position(orbit, phase + i / 3);
    ctx.beginPath();
    ctx.arc(x, y, 3.5 / scale, 0, 2 * Math.PI);
    ctx.fill();
  }
  ctx.restore();
}

// Approximate the linear-light passes on browsers without float render targets.
export function project(frame, x, y) {
  const z = -y - frame.z;
  const k = .74 * frame.height / (frame.scale * Math.max(.5, 1 - z * .06 - .42 * .03));
  return [frame.width * .5 + (x - frame.x) * k, frame.height * .485 + z * .98 * k];
}

export function draw2D(ctx, frame) {
  const { width, height, orbit, bodies, proximity, opacity } = frame;
  const background = ctx.createRadialGradient(width / 2, height / 2, 0, width / 2, height / 2, Math.hypot(width, height) / 2);
  background.addColorStop(0, '#060a16');
  background.addColorStop(1, '#030510');
  ctx.fillStyle = background;
  ctx.fillRect(0, 0, width, height);
  ctx.save();
  ctx.globalAlpha = opacity;
  const guide = ctx.createLinearGradient(0, 0, width, 0);
  guide.addColorStop(0, '#305d70');
  guide.addColorStop(1, '#634769');
  ctx.strokeStyle = guide;
  ctx.lineJoin = 'round';
  ctx.lineWidth = Math.max(1.38, 1.43 * height / 1080);
  ctx.beginPath();
  const vertex = i => {
    const j = 2 * (i % orbit.samples);
    return project(frame, orbit.points[j], orbit.points[j + 1]);
  };
  for (const [from, end] of frame.ranges) {
    ctx.moveTo(...vertex(from));
    for (let i = from + 2; i < end; i += 2) ctx.lineTo(...vertex(i));
    ctx.lineTo(...vertex(end));
  }
  ctx.stroke();
  ctx.globalCompositeOperation = 'screen';
  const points = new Float32Array(trailSize * 2);
  bodies.forEach((p, body) => {
    sampleTrail(frame, body, points);
    const rgb = palette[body].map(c => Math.round(200 * Math.sqrt(c))).join(',');
    ctx.strokeStyle = 'rgb(' + rgb + ')';
    for (let i = frame.firstTrail; i < steps; i += 12) {
      const end = Math.min(steps, i + 12);
      const age = (i + end) / (2 * steps);
      ctx.globalAlpha = opacity * age ** .9;
      ctx.lineWidth = Math.max(1.38, (.35 + 1.1 * Math.sqrt(age)) * 1.5 * height / 1080);
      ctx.beginPath();
      for (let j = i; j <= end; j++) ctx.lineTo(...project(frame, points[2 * j], points[2 * j + 1]));
      ctx.stroke();
    }
    const [x, y] = project(frame, ...p);
    const r = 112.5 * Math.max(.45, height / 1080);
    const light = ctx.createRadialGradient(x, y, 0, x, y, r);
    light.addColorStop(0, '#fff');
    light.addColorStop(.035, '#ffffffbd');
    light.addColorStop(.08, 'rgba(' + rgb + ',.62)');
    light.addColorStop(.24, 'rgba(' + rgb + ',' + (.22 + .09 * proximity[body]) + ')');
    light.addColorStop(.65, 'rgba(' + rgb + ',.05)');
    light.addColorStop(1, 'rgba(' + rgb + ',0)');
    ctx.globalAlpha = opacity;
    ctx.fillStyle = light;
    ctx.fillRect(x - r, y - r, r * 2, r * 2);
  });
  ctx.restore();
}
