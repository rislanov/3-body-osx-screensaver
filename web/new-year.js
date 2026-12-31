// NewYearOrbit.swift stores three independent (x, y) pairs per sample, in
// 1080 × 1350 design pixels measured from the top left.
export async function loadNewYear() {
  async function get(url) {
    const response = await fetch(url);
    if (!response.ok) throw new Error(`HTTP ${response.status}: ${url}`);
    return response;
  }
  const { tracks, mask, samples, period } = await (await get('./new-year.json')).json();
  const image = new Image();
  image.src = mask;
  const [buffer] = await Promise.all([get(tracks).then(r => r.arrayBuffer()), image.decode()]);
  if (buffer.byteLength !== samples * 24 || !(period > 0) || samples < 2 ||
      image.naturalWidth !== 2160 || image.naturalHeight !== 2700) {
    throw new Error('Invalid New Year assets');
  }
  return { data: new DataView(buffer), image, samples, period };
}

export function newYearFrame({ data, image, samples, period }, elapsed, seconds, width, height) {
  const phase = (elapsed % period) / period * samples;
  const i = Math.floor(phase);
  const bodies = new Float32Array(6);
  for (let j = 0; j < 6; j++) {
    const a = data.getFloat32(i * 24 + j * 4, true);
    const b = data.getFloat32((i + 1) % samples * 24 + j * 4, true);
    bodies[j] = a + (b - a) * (phase - i);
  }
  // The drift clock keeps running across the orbit seam, independent of speed.
  const drift = [36 * Math.sin(seconds * .037), 18 * (1 - Math.cos(seconds * .057))];
  const scale = Math.min(width / 1080, height / 1350);
  return { image, bodies, drift, scale, width, height };
}

// A small outline for the rail, available before the light masks download.
export function drawTreeIcon(ctx) {
  const { width, height } = ctx.canvas;
  const scale = Math.min(width, height) / 100;
  ctx.save();
  ctx.translate(width / 2, height / 2);
  ctx.scale(scale, scale);
  ctx.lineWidth = 2 / scale;
  ctx.shadowColor = ctx.strokeStyle = '#52eab7';
  ctx.shadowBlur = 5;
  ctx.stroke(new Path2D('M0 -36 C-3 -14 -50 1 -18 -5 S6 -26 0 -36 C3 -14 50 1 18 -5 S-6 -26 0 -36 M-10 -10 C-15 6 -47 21 -24 18 S13 1 4 -12 M10 -10 C15 6 47 21 24 18 S-13 1 -4 -12 M-6 12 C24 46 -24 46 6 12'));
  ctx.shadowColor = '#ffb537';
  ctx.fillStyle = '#ffe5a3';
  for (const [x, y] of [[0,-36], [-24,18], [24,18]]) {
    ctx.beginPath();
    ctx.arc(x, y, 4 / scale, 0, 2 * Math.PI);
    ctx.fill();
  }
  ctx.restore();
}

// Direct display RGB, equivalent to newYearFragment writing to Metal's sRGB target.
export const treeFragment = `
  in vec2 uv;
  uniform vec2 viewport, drift, bodies[3];
  uniform float scale;
  uniform sampler2D masks;

  vec3 star(vec2 p, bool gold) {
    vec2 v = abs(p) / (gold ? 18. : 12.);
    float r2 = dot(v,v);
    if (r2 > 144.) return vec3(0.);
    float halo = exp(-1.4*r2) + .18*exp(-.14*r2) + .08*exp(-r2/22.);
    halo += .45*exp(-v.y*8.-v.x*.44) + .6*exp(-v.x*9.-v.y*.34);
    halo += .15*(exp(-abs(v.x-v.y)*11.) + exp(-(v.x+v.y)*11.))*exp(-r2/6.);
    return halo * (gold ? vec3(1380,660,174) : vec3(1100,360,90))
        + exp(-6.*r2)*vec3(700,800,920);
  }
  vec3 winterSky(vec2 p) {
    vec3 sky = vec3(2,5,16) + vec3(1,17,21)*exp(-dot(p,p)/220000.);
    vec2 cell = floor(p/36.);
    vec3 h = fract(cell.xyx * vec3(.1031,.1030,.0973));
    h += dot(h, h.yzx+33.33);
    h = fract((h.xxy+h.yzz)*h.zyx);
    vec2 d = (fract(p/36.)-.15-.7*h.xy)*36.;
    float size = .35 + 1.5*h.z*h.z*h.z;
    float r2 = dot(d,d)/(size*size);
    return sky + vec3(153,194,245)*(.12+.68*fract(h.x*41.))*(exp(-1.4*r2)+.18*exp(-.14*r2));
  }
  void main() {
    vec2 canvas = vec2(1080,1350);
    vec2 center = (uv-.5)*vec2(1.,-1.)*viewport/scale;
    vec2 p = center + .5*canvas - drift;
    vec3 m = texture(masks,p/canvas).rgb*2.;
    if (any(lessThan(p,vec2(0.))) || any(greaterThan(p,canvas))) m = vec3(0.);
    vec3 tree = m.r*vec3(40,242,157) + m.g*vec3(112,254,196) + m.b*vec3(31,224,175);
    for (int i=0; i<3; ++i) tree += star(p-bodies[i], i==1);
    vec3 sky = winterSky(center-vec2(0,81));
    color = vec4(1.-exp(-(sky+tree)/255.), 1.);
  }`;

// Canvas fallback. Tint the intensity channels once, then composite the moving
// lights with screen blending (the same exponential response as the shader).
function tintMask(image) {
  const canvas = document.createElement('canvas');
  canvas.width = 1080;
  canvas.height = 1350;
  const ctx = canvas.getContext('2d');
  ctx.drawImage(image, 0, 0, canvas.width, canvas.height);
  const pixels = ctx.getImageData(0, 0, canvas.width, canvas.height);
  const d = pixels.data;
  const light = c => 255 * (1 - Math.exp(-2 * c / (255 * 255)));
  for (let i = 0; i < d.length; i += 4) {
    const r = d[i], g = d[i+1], b = d[i+2];
    d[i] = light(40*r + 112*g + 31*b);
    d[i+1] = light(242*r + 254*g + 224*b);
    d[i+2] = light(157*r + 196*g + 175*b);
  }
  ctx.putImageData(pixels, 0, 0);
  return canvas;
}

// Cache the stationary sky across frames instead of repainting each speck.
function winterSky(width, height, scale) {
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  const ctx = canvas.getContext('2d');
  const y = height / 2 + 81 * scale;
  const sky = ctx.createRadialGradient(width / 2, y, 0, width / 2, y, 900 * scale);
  sky.addColorStop(0, '#031523');
  sky.addColorStop(1, '#020510');
  ctx.fillStyle = sky;
  ctx.fillRect(0, 0, width, height);
  ctx.fillStyle = '#99c2f5';
  let seed = 42;
  const random = () => (seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 4294967296;
  const count = Math.min(6000, width * height / (36 * scale) ** 2);
  for (let i = 0; i < count; i++) {
    const size = (.7 + 3 * random() ** 3) * scale;
    ctx.globalAlpha = .1 + .5 * random();
    ctx.fillRect(width * random(), height * random(), size, size);
  }
  return canvas;
}

let tinted, sky;
export function drawTree2D(ctx, { image, width, height, scale, drift, bodies }) {
  tinted ??= tintMask(image);
  if (sky?.width !== width || sky.height !== height) sky = winterSky(width, height, scale);
  ctx.drawImage(sky, 0, 0);
  ctx.save();
  ctx.translate(width / 2, height / 2);
  ctx.scale(scale, scale);
  ctx.translate(drift[0] - 540, drift[1] - 675);
  ctx.globalCompositeOperation = 'screen';
  ctx.imageSmoothingQuality = 'high';
  ctx.drawImage(tinted, 0, 0);
  for (let i = 0; i < 3; i++) {
    const x = bodies[i*2], y = bodies[i*2+1], r = i === 1 ? 180 : 120;
    const halo = ctx.createRadialGradient(x, y, 0, x, y, r);
    halo.addColorStop(0, '#fff');
    halo.addColorStop(.04, '#ffebac');
    halo.addColorStop(.1, '#ff8d31ca');
    halo.addColorStop(.3, '#ff822844');
    halo.addColorStop(1, '#ff822800');
    ctx.fillStyle = halo;
    ctx.fillRect(x-r, y-r, 2*r, 2*r);
    ctx.fillStyle = '#ffcb6c70';
    ctx.fillRect(x-r*.6, y-1, r*1.2, 2);
    ctx.fillRect(x-1, y-r*.6, 2, r*1.2);
  }
  ctx.restore();
}
