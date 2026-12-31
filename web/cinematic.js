import { palette, sampleTrail, trailSize } from './orbits.js';
import { treeFragment } from './new-year.js';

// GLSL equivalents of the Cinematic passes in Sources/Rendering/Shaders.metal.
// Catalogue y points up. Metal stores -y as world z. WebGL texture UVs also
// point up, so only the final screen-space dither needs a vertical flip.
const project = `
  uniform vec2 viewport;
  uniform vec3 camera;
  uniform vec3 colors[3];
  vec2 project(vec2 point) {
    float z = -point.y - camera.y;
    float k = 1.48 / camera.z / max(.5, 1. - z * .06 - .42 * .03);
    return vec2((point.x-camera.x)*viewport.y/viewport.x, -.98*z)*k + vec2(0., .03);
  }
`;
const stripVertex = project + `
  layout(location=0) in vec4 segment;
  uniform int body;
  out vec3 tint;
  out float side, age;
  void main() {
    vec2 p = project(segment.xy);
    vec2 d = (project(segment.zw) - p) * viewport;
    vec2 normal = length(d) > 1e-5 ? normalize(vec2(-d.y, d.x)) : vec2(0.,1.);
    side = (gl_VertexID % 2 == 0) ? -1. : 1.;
    if (body < 0) {
      age = .30;
      float t = smoothstep(-1.5, 1.5, segment.x - .45 * segment.y);
      tint = mix(vec3(.17,.26,.46), mix(colors[0], colors[1], t), .24);
    } else {
      age = float(gl_VertexID / 2) / ${trailSize - 1}.;
      tint = colors[body] * .55;
    }
    float radius = max(1.15, mix(.35,1.45,sqrt(age))*max(.65,viewport.y/1080.)*1.25);
    gl_Position = vec4(p + normal * side * radius * 2. / viewport, 0., 1.);
  }`;
const stripFragment = `
  uniform float opacity;
  in vec3 tint;
  in float side, age;
  void main() {
    float aa = 1. - smoothstep(.2, 1., abs(side));
    color = vec4(tint * opacity * aa * pow(max(age,0.),1.6) * 1.5, 1.);
  }`;
const starVertex = project + `
  uniform vec3 stars[3];
  out vec2 uv;
  out vec3 tint;
  out float proximity;
  void main() {
    vec3 star = stars[gl_InstanceID];
    tint = colors[gl_InstanceID];
    proximity = star.z;
    uv = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2. - 1.;
    float radius = 112.5 * max(.45, viewport.y / 1080.);
    gl_Position = vec4(project(star.xy) + uv * radius * 2. / viewport, 0., 1.);
  }`;
const starFragment = `
  in vec2 uv;
  uniform float opacity;
  in vec3 tint;
  in float proximity;
  void main() {
    float r = length(uv);
    float core = exp(-r*r/.0012);
    float corona = exp(-r*26.)*1.28;
    float halo = exp(-r*5.5)*.135*(1.-smoothstep(.65,1.,r));
    float rays = exp(-abs(uv.x)*230.-abs(uv.y)*26.) + exp(-abs(uv.y)*230.-abs(uv.x)*26.);
    float glow = corona*(1.+.28*proximity) + halo*(1.+.85*proximity) + rays*.055;
    color = vec4((mix(tint,vec3(1.),.5)*core*4.8 + tint*glow) * opacity, 1.);
  }`;
const fullscreen = `
  out vec2 uv;
  void main() {
    uv = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
    gl_Position = vec4(uv*2.-1.,0.,1.);
  }`;
const background = `
  in vec2 uv;
  void main() {
    vec2 p = (uv-.5)*vec2(1.,1.2);
    color = vec4(vec3(.0008,.0014,.004) + vec3(.001,.0017,.004)*exp(-dot(p,p)*3.5), 1.);
  }`;
const blur = `
  in vec2 uv;
  uniform sampler2D source;
  uniform bool horizontal;
  void main() {
    vec2 stepUV = (horizontal ? vec2(2.,0.) : vec2(0.,1.)) / vec2(textureSize(source,0));
    vec3 sum = vec3(0.);
    float weight = 0.;
    for (int i = -8; i <= 8; i++) {
      float w = exp(-float(i*i)/22.);
      vec3 v = texture(source,uv+float(i)*stepUV).rgb;
      sum += (horizontal ? max(v-.8,0.) : v)*w;
      weight += w;
    }
    color = vec4(sum/weight, 1.);
  }`;
const composite = `
  in vec2 uv;
  uniform sampler2D source, bloom;
  void main() {
    vec3 c = texture(source,uv).rgb + .5*texture(bloom,uv).rgb;
    vec2 pixel = vec2(gl_FragCoord.x, float(textureSize(source,0).y)-gl_FragCoord.y);
    float noise = fract(sin(dot(pixel,vec2(12.9898,78.233)))*43758.5453)-.5;
    c = max(c/(1.+c) + noise/3500., 0.);
    // Metal writes to an sRGB attachment. Encode explicitly for the canvas.
    vec3 srgb = mix(1.055*pow(c,vec3(1./2.4))-.055, 12.92*c, lessThanEqual(c,vec3(.0031308)));
    color = vec4(srgb,1.);
  }`;

// Each pair of vertices shares a position and a point along its tangent.
function strip(points, vertices, closed, first = 0) {
  const n = points.length;
  for (let i = first * 2; i < vertices.length / 4; i += 2) {
    const p = i % n;
    const prev = p === first * 2 ? (closed ? n - 2 : p) : p - 2;
    const next = p + 2 === n ? (closed ? 0 : p) : p + 2;
    const j = i * 4;
    vertices[j] = vertices[j+4] = points[p];
    vertices[j+1] = vertices[j+5] = points[p+1];
    vertices[j+2] = vertices[j+6] = points[p] + (points[next] - points[prev]);
    vertices[j+3] = vertices[j+7] = points[p+1] + (points[next+1] - points[prev+1]);
  }
  return vertices;
}

export function webgl(canvas) {
  const gl = canvas.getContext('webgl2', { alpha: false, antialias: false, depth: false });
  if (!gl || !(gl.getExtension('EXT_color_buffer_float') || gl.getExtension('EXT_color_buffer_half_float'))) {
    throw new Error('Floating point rendering unavailable');
  }
  function program(vertex, fragment, names = []) {
    const id = gl.createProgram();
    function attach(type, code) {
      const shader = gl.createShader(type);
      gl.shaderSource(shader, '#version 300 es\n' + code);
      gl.compileShader(shader);
      if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader));
      gl.attachShader(id, shader);
      gl.deleteShader(shader);
    }
    attach(gl.VERTEX_SHADER, vertex);
    attach(gl.FRAGMENT_SHADER, 'precision highp float; precision highp sampler2D; out vec4 color;\n' + fragment);
    gl.linkProgram(id);
    if (!gl.getProgramParameter(id, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(id));
    const result = { id };
    for (const name of names) result[name] = gl.getUniformLocation(id, name);
    return result;
  }
  const common = ['viewport', 'camera', 'colors', 'opacity'];
  const sky = program(fullscreen, background);
  const lines = program(stripVertex, stripFragment, [...common, 'body']);
  const stars = program(starVertex, starFragment, [...common, 'stars']);
  const filter = program(fullscreen, blur, ['horizontal']);
  const finish = program(fullscreen, composite, ['bloom']);
  gl.useProgram(finish.id);
  gl.uniform1i(finish.bloom, 1);
  gl.blendFuncSeparate(gl.ONE, gl.ONE, gl.ZERO, gl.ONE);

  function texture2D() {
    const texture = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, texture);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    return texture;
  }

  function target() {
    const texture = texture2D();
    const buffer = gl.createFramebuffer();
    gl.bindFramebuffer(gl.FRAMEBUFFER, buffer);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texture, 0);
    return { texture, buffer };
  }

  function pass(dest, width, height, shader, source) {
    gl.bindFramebuffer(gl.FRAMEBUFFER, dest?.buffer ?? null);
    if (dest && (dest.width !== width || dest.height !== height)) {
      gl.bindTexture(gl.TEXTURE_2D, dest.texture);
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA16F, width, height, 0, gl.RGBA, gl.HALF_FLOAT, null);
      if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE) throw new Error('Incomplete HDR buffer');
      dest.width = width;
      dest.height = height;
    }
    gl.viewport(0, 0, width, height);
    gl.useProgram(shader.id);
    if (source) gl.bindTexture(gl.TEXTURE_2D, source.texture);
    if (shader === filter) gl.uniform1i(filter.horizontal, source === hdr);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }

  const hdr = target(), horizontal = target(), bloom = target();
  const guide = gl.createBuffer(), trail = gl.createBuffer();
  const points = new Float32Array(trailSize * 2), vertices = new Float32Array(trailSize * 8);
  const colors = new Float32Array(palette.flat()), lights = new Float32Array(9);
  let tree, masks;
  function drawTree({ image, width, height, scale, drift, bodies }) {
    if (!tree) {
      tree = program(fullscreen, treeFragment, ['viewport', 'scale', 'drift', 'bodies']);
      // WebGL2 only guarantees 2048 pixels. Half resolution preserves the aspect ratio.
      if (image.naturalHeight > gl.getParameter(gl.MAX_TEXTURE_SIZE)) {
        const half = document.createElement('canvas');
        half.width = image.naturalWidth / 2;
        half.height = image.naturalHeight / 2;
        half.getContext('2d').drawImage(image, 0, 0, half.width, half.height);
        image = half;
      }
      masks = texture2D();
      // These are intensity channels, not a color photograph.
      gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL, gl.NONE);
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, image);
      gl.generateMipmap(gl.TEXTURE_2D);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
      if (gl.getError() !== gl.NO_ERROR) throw new Error('Cannot upload New Year mask');
    }
    gl.useProgram(tree.id);
    gl.uniform2f(tree.viewport, width, height);
    gl.uniform1f(tree.scale, scale);
    gl.uniform2fv(tree.drift, drift);
    gl.uniform2fv(tree.bodies, bodies);
    pass(null, width, height, tree, { texture: masks });
  }
  let current;
  return frame => {
    if (frame.image) return drawTree(frame);
    const { orbit, width, height, bodies, proximity } = frame;
    function use(shader) {
      gl.useProgram(shader.id);
      gl.uniform2f(shader.viewport, width, height);
      gl.uniform3f(shader.camera, frame.x, frame.z, frame.scale);
      gl.uniform3fv(shader.colors, colors);
      gl.uniform1f(shader.opacity, frame.opacity);
    }
    pass(hdr, width, height, sky);
    gl.enable(gl.BLEND);
    use(lines);
    gl.enableVertexAttribArray(0);
    gl.bindBuffer(gl.ARRAY_BUFFER, guide);
    if (current !== orbit) {
      const path = new Float32Array((orbit.samples + 1) * 8);
      gl.bufferData(gl.ARRAY_BUFFER, strip(orbit.points, path, true), gl.STATIC_DRAW);
      current = orbit;
    }
    gl.vertexAttribPointer(0, 4, gl.FLOAT, false, 0, 0);
    gl.uniform1i(lines.body, -1);
    for (const [from, end] of frame.ranges) {
      gl.drawArrays(gl.TRIANGLE_STRIP, from * 2, (end - from + 1) * 2);
    }
    gl.bindBuffer(gl.ARRAY_BUFFER, trail);
    gl.vertexAttribPointer(0, 4, gl.FLOAT, false, 0, 0);
    for (let i = 0; i < 3; i++) {
      sampleTrail(frame, i, points);
      gl.bufferData(gl.ARRAY_BUFFER, strip(points, vertices, false, frame.firstTrail), gl.STREAM_DRAW);
      gl.uniform1i(lines.body, i);
      gl.drawArrays(gl.TRIANGLE_STRIP, 2 * frame.firstTrail, 2 * (trailSize - frame.firstTrail));
      lights.set(bodies[i], i * 3);
      lights[i * 3 + 2] = proximity[i];
    }
    gl.disableVertexAttribArray(0);
    use(stars);
    gl.uniform3fv(stars.stars, lights);
    gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, 3);
    gl.disable(gl.BLEND);

    const w = Math.max(1, width >> 1), h = Math.max(1, height >> 1);
    pass(horizontal, w, h, filter, hdr);
    pass(bloom, w, h, filter, horizontal);
    gl.activeTexture(gl.TEXTURE1);
    gl.bindTexture(gl.TEXTURE_2D, bloom.texture);
    gl.activeTexture(gl.TEXTURE0);
    pass(null, width, height, finish, hdr);
  };
}
