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
    let width = 0, height = 0;
    const points = new Float32Array(samples * 2);
    for (let i = 0; i < samples; i++) {
      const offset = (index * samples + i) * 8;
      const x = points[2 * i] = data.getFloat32(offset, true);
      const y = points[2 * i + 1] = data.getFloat32(offset + 4, true);
      width = Math.max(width, Math.abs(x));
      height = Math.max(height, Math.abs(y));
    }
    return { ...entry, points, samples, width, height };
  });
}

// Periodic Catmull–Rom interpolation, matching Orbit.positions(at:).
export function position({ points, samples }, phase) {
  const index = (phase % 1) * samples;
  const i = Math.floor(index), t = index - i;
  function interpolate(axis) {
    const at = k => points[2 * ((i + k + samples) % samples) + axis];
    const a = at(-1), b = at(0), c = at(1), d = at(2);
    const first = (c - a) / 2, last = (d - b) / 2;
    return b + t * (first + t * (3 * (c - b) - 2 * first - last + t * (first + last - 2 * (c - b))));
  }
  return [interpolate(0), interpolate(1)];
}

export const colors = ['62,225,255', '255,139,223', '255,186,128'];

export function fit(orbit, w, h) {
  return Math.min(w / orbit.width, h / orbit.height) * 0.5;
}

// Canvas also supplies the small diagrams, without creating eight WebGL contexts.
export function draw2D(ctx, orbit, scale, phase, lineWidth, tint) {
  const { points, samples } = orbit;
  const { width, height } = ctx.canvas;
  ctx.clearRect(0, 0, width, height);
  ctx.save();
  ctx.translate(width / 2, height / 2);
  ctx.scale(scale, -scale);
  ctx.lineWidth = lineWidth / scale;
  ctx.lineJoin = ctx.lineCap = 'round';
  const gradient = ctx.createLinearGradient(-orbit.width, 0, orbit.width, 0);
  gradient.addColorStop(0, '#60ccff');
  gradient.addColorStop(1, '#ef99eb');
  ctx.strokeStyle = tint || gradient;
  ctx.globalAlpha = tint ? .85 : .58;
  ctx.beginPath();
  const step = tint ? 6 : 2;
  for (let i = 0; i < points.length; i += step * 2) ctx.lineTo(points[i], points[i + 1]);
  ctx.closePath();
  ctx.stroke();
  for (let body = 0; body < 3; body++) {
    const head = phase + body / 3;
    const [x, y] = position(orbit, head);
    ctx.strokeStyle = ctx.shadowColor = tint || `rgb(${colors[body]})`;
    ctx.shadowBlur = tint ? 5 : lineWidth * 2;
    let px = x, py = y;
    const end = Math.floor(head * samples);
    for (let j = 0; j < 32; j++) {
      ctx.globalAlpha = (1 - j / 32) ** 2;
      ctx.beginPath();
      ctx.moveTo(px, py);
      for (let k = 0; k < 64; k += step) {
        const i = (end + samples - j * 64 - k) % samples;
        px = points[2 * i];
        py = points[2 * i + 1];
        ctx.lineTo(px, py);
      }
      ctx.stroke();
    }
    if (tint) {
      ctx.globalAlpha = 1;
      ctx.fillStyle = 'white';
      ctx.beginPath();
      ctx.arc(x, y, lineWidth * 1.75 / scale, 0, 2 * Math.PI);
      ctx.fill();
    }
  }
  ctx.restore();
}

// One closed strip. Duplicate the seam at phase 1 so interpolation never runs backwards.
function strip({ points, samples }) {
  const vertices = new Float32Array((samples + 1) * 2 * 6);
  let cursor = 0;
  for (let i = 0; i <= samples; i++) {
    const p = (i % samples) * 2;
    const before = (p + points.length - 2) % points.length;
    const after = (p + 2) % points.length;
    const dx = points[after] - points[before], dy = points[after + 1] - points[before + 1];
    const length = Math.hypot(dx, dy) || 1;
    for (const side of [-1, 1]) {
      vertices[cursor++] = points[p];
      vertices[cursor++] = points[p + 1];
      vertices[cursor++] = -dy / length;
      vertices[cursor++] = dx / length;
      vertices[cursor++] = side;
      vertices[cursor++] = i / samples;
    }
  }
  return vertices;
}

export function webgl(canvas) {
  const gl = canvas.getContext('webgl2', { antialias: false, depth: false });
  if (!gl) throw new Error('WebGL2 unavailable');
  const program = gl.createProgram();
  function shader(type, code) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, code);
    gl.compileShader(shader);
    if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader));
    gl.attachShader(program, shader);
    gl.deleteShader(shader);
  }
  shader(gl.VERTEX_SHADER, `#version 300 es
    layout(location=0) in vec2 point;
    layout(location=1) in vec2 normal;
    layout(location=2) in vec2 edge;
    uniform vec2 viewport;
    uniform float scale, line;
    out vec3 path;
    void main() {
      path = vec3(edge.x * (line * 3.0 + 1.0), edge.y, point.x * scale / viewport.x + .5);
      gl_Position = vec4((point * scale + normal * path.x) * 2.0 / viewport, 0., 1.);
    }`);
  shader(gl.FRAGMENT_SHADER, `#version 300 es
    precision highp float;
    in vec3 path;
    uniform float phase, line;
    out vec4 color;
    void main() {
      // Nearest star ahead along the path, wrapping across the period boundary.
      float offset = fract(path.y - phase) * 3.0;
      float age = fract(-offset);
      vec3 light = offset > 2.0 ? vec3(.19,.91,1.) :
                   offset > 1.0 ? vec3(1.,.69,.45) : vec3(1.,.52,.89);
      float trail = pow(1.0 - age, 6.0);
      float x = abs(path.x);
      float radius = line * (.38 + .28 * trail);
      float core = 1.0 - smoothstep(radius - .65, radius + .65, x);
      float halo = exp(-x * 1.6 / line);
      vec3 outline = mix(vec3(.18,.54,.78), vec3(.85,.46,.82), path.z);
      vec3 base = mix(outline, light, .1 + .9 * sqrt(trail));
      float intensity = core * (.83 + .31 * trail) + halo * (.085 + .23 * trail);
      color = vec4(base, 1.) * min(1.2, intensity);
    }`);
  gl.linkProgram(program);
  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program));
  gl.useProgram(program);
  gl.enable(gl.BLEND);
  gl.blendEquation(gl.MAX);
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
  for (let i = 0; i < 3; i++) {
    gl.enableVertexAttribArray(i);
    gl.vertexAttribPointer(i, 2, gl.FLOAT, false, 24, i * 8);
  }
  const uniform = name => gl.getUniformLocation(program, name);
  const viewport = uniform('viewport'), zoom = uniform('scale'), phase = uniform('phase'), line = uniform('line');
  let current;
  return (orbit, scale, time, thickness) => {
    if (orbit !== current) {
      gl.bufferData(gl.ARRAY_BUFFER, strip(orbit), gl.STATIC_DRAW);
      current = orbit;
    }
    gl.viewport(0, 0, canvas.width, canvas.height);
    gl.clear(gl.COLOR_BUFFER_BIT);
    gl.uniform2f(viewport, canvas.width, canvas.height);
    gl.uniform1f(zoom, scale);
    gl.uniform1f(phase, time);
    gl.uniform1f(line, thickness);
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, 2 * (orbit.samples + 1));
  };
}
