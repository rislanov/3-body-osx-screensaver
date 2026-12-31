import { colors, draw2D, fit, loadOrbits, position, webgl } from './orbits.js';

const find = selector => document.querySelector(selector);
const stage = find('#stage'), rail = find('nav'), message = find('#message');
const play = find('#play'), speed = find('#speed'), expand = find('#expand');
const about = find('dialog');
const reduced = matchMedia('(prefers-reduced-motion: reduce)');

find('#about').onclick = () => about.showModal();
about.onclick = event => {
  const rect = about.getBoundingClientRect();
  if (event.clientX < rect.left || event.clientX > rect.right ||
      event.clientY < rect.top || event.clientY > rect.bottom) about.close();
};

const sky = document.createElement('canvas');
sky.id = 'sky';
sky.ariaHidden = 'true';
document.body.prepend(sky);
function drawSky() {
  const ctx = sky.getContext('2d');
  sky.width = innerWidth * 2;
  sky.height = innerHeight * 2;
  let seed = 13;
  const random = () => (seed = seed * 16807 % 2147483647) / 2147483647;
  for (let i = 0; i < sky.width * sky.height / 53000; i++) {
    ctx.fillStyle = `rgba(206,224,255,${.12 + .68 * random()})`;
    ctx.beginPath();
    ctx.arc(random() * sky.width, random() * sky.height, random() * 1.4 + .55, 0, Math.PI * 2);
    ctx.fill();
  }
}

function start(orbits) {
  const controls = find('.controls');
  let canvas = stage.querySelector('canvas'), render;
  let current, scale, dpr, elapsed = 0, duration, last, frame;
  let playing = !reduced.matches;
  const number = n => String(n).padStart(2, '0');
  // Start with separated stars on the wings and tail of Dragonfly.
  const initial = orbit => orbit.id === 'dragonfly' ? 10019 / orbit.samples : .13;
  const stars = colors.map(color => {
    const star = document.createElement('span');
    star.className = 'star';
    star.style.setProperty('--light', color);
    stage.append(star);
    return star;
  });

  function fallback() {
    // A canvas with an existing or lost GL context cannot switch to 2D in place.
    const replacement = canvas.cloneNode();
    canvas.replaceWith(replacement);
    canvas = replacement;
    const ctx = canvas.getContext('2d');
    render = (...args) => draw2D(ctx, ...args);
  }
  try {
    render = webgl(canvas);
    canvas.addEventListener('webglcontextlost', () => { fallback(); resize(); }, { once: true });
  } catch {
    fallback();
  }

  const buttons = orbits.map((orbit, i) => {
    const button = document.createElement('button');
    const icon = document.createElement('canvas');
    icon.ariaHidden = 'true';
    button.append(icon, orbit.title);
    button.onclick = () => select(i);
    rail.append(button);
    return button;
  });

  function draw() {
    const orbit = orbits[current];
    const phase = (initial(orbit) + elapsed / duration) % 1;
    const line = Math.min(2.45, Math.max(1.45, canvas.clientWidth / 650));
    render(orbit, scale, phase, dpr * line);
    stars.forEach((star, i) => {
      const [x, y] = position(orbit, phase + i / 3);
      star.style.transform = `translate(${(canvas.width / 2 + x * scale) / dpr}px, ${(canvas.height / 2 - y * scale) / dpr}px)`;
    });
  }

  function resize() {
    drawSky();
    dpr = Math.min(devicePixelRatio, 2);
    canvas.width = Math.round(canvas.clientWidth * dpr);
    canvas.height = Math.round(canvas.clientHeight * dpr);
    const tints = ['#72dcff', '#ffbbdb', '#b59cff', '#e5bdff', '#ff9fbd', '#71bcff', '#f7ce9a', '#efb5cb'];
    buttons.forEach((button, i) => {
      const icon = button.firstChild;
      if (!icon.clientWidth) return;
      icon.width = icon.clientWidth * 2;
      icon.height = icon.clientHeight * 2;
      const orbit = orbits[i];
      draw2D(icon.getContext('2d'), orbit, fit(orbit, icon.width, icon.height) * .82,
        initial(orbit), 2, tints[i]);
    });
    layout();
  }

  function layout() {
    scale = fit(orbits[current], canvas.width * .86, canvas.height * .91);
    const chosen = buttons[current];
    const left = chosen.offsetLeft - (rail.clientWidth - chosen.offsetWidth) / 2;
    rail.scrollLeft = left - rail.offsetLeft;
    draw();
  }

  function select(index) {
    current = (index + orbits.length) % orbits.length;
    const orbit = orbits[current];
    elapsed = 0;
    // Keep the native time parameter within each curve. Compress long periods for the demo.
    duration = Math.max(18, Math.min(66, orbit.period));
    find('h1').textContent = orbit.title;
    find('#count').textContent = number(current + 1) + ' / ' + number(orbits.length);
    buttons.forEach((button, i) => {
      if (i === current) button.setAttribute('aria-current', 'true');
      else button.removeAttribute('aria-current');
    });
    if (location.hash !== '#' + orbit.id) {
      try {
        history.replaceState(null, '', '#' + orbit.id);
      } catch (error) {
        // A browser may throttle history updates during rapid navigation.
        if (error.name !== 'SecurityError') throw error;
      }
    }
    if (scale) layout();
  }

  function fromHash() {
    select(Math.max(0, orbits.findIndex(orbit => orbit.id === location.hash.slice(1))));
  }
  function tick(now) {
    if (last !== undefined) elapsed += Math.min(100, now - last) * Number(speed.value) / 1000;
    last = now;
    if (elapsed >= duration) select(current + 1);
    else draw();
    frame = requestAnimationFrame(tick);
  }
  // Let the fullscreen view become a screensaver. Pointer, touch and keyboard
  // input always bring the controls back, including while playback is paused.
  let idleTimer;
  function reveal() {
    if (!document.fullscreenElement && !idleTimer) return;
    clearTimeout(idleTimer);
    idleTimer = undefined;
    const root = document.documentElement;
    root.classList.remove('immersive');
    if (document.fullscreenElement && playing && !about.open && !reduced.matches) {
      idleTimer = setTimeout(() => {
        if (!document.querySelector(':focus-visible') && document.activeElement !== speed) {
          root.classList.add('immersive');
        }
      }, 3000);
    }
  }
  function sync() {
    reveal();
    cancelAnimationFrame(frame);
    play.classList.toggle('paused', !playing);
    play.setAttribute('aria-label', playing ? 'Pause' : 'Play');
    play.title = play.getAttribute('aria-label') + ' (Space)';
    last = undefined;
    if (playing && !document.hidden && !about.open) frame = requestAnimationFrame(tick);
  }
  play.onclick = () => { playing = !playing; sync(); };
  find('#prev').onclick = () => select(current - 1);
  find('#next').onclick = () => select(current + 1);
  expand.hidden = !document.fullscreenEnabled;
  expand.onclick = async () => {
    try {
      if (document.fullscreenElement) await document.exitFullscreen();
      else await document.documentElement.requestFullscreen();
    } catch {
      // A rejected or interrupted fullscreen transition can be retried.
      reveal();
    }
  };
  // Preserve native Space activation for keyboard focus, but allow the player
  // shortcut immediately after choosing a control with a pointer.
  document.addEventListener('click', event => {
    if (event.detail > 0) event.target.closest('main button')?.blur();
  });
  let pointerSpeed = false;
  speed.onpointerdown = () => { pointerSpeed = true; };
  speed.onkeydown = () => { pointerSpeed = false; };
  speed.onchange = () => { if (pointerSpeed) speed.blur(); };
  for (const event of ['pointermove', 'pointerdown', 'keydown', 'focusin', 'change']) {
    document.addEventListener(event, reveal, { passive: true });
  }
  document.addEventListener('fullscreenchange', () => {
    expand.setAttribute('aria-label', document.fullscreenElement ? 'Exit fullscreen' : 'Enter fullscreen');
    reveal();
  });
  document.addEventListener('keydown', event => {
    if (event.repeat || about.open || event.altKey || event.metaKey || event.ctrlKey || event.target === speed) return;
    if (event.key === 'ArrowLeft') select(current - 1);
    else if (event.key === 'ArrowRight') select(current + 1);
    else if (event.code === 'Space' && !event.target.closest('button')) play.click();
    else if (event.key.toLowerCase() === 'f' && !expand.hidden) expand.click();
    else return;
    event.preventDefault();
  });
  let touch;
  stage.addEventListener('touchstart', event => {
    touch = event.touches.length === 1 ? event.touches[0] : null;
  }, { passive: true });
  stage.addEventListener('touchend', event => {
    if (!touch) return;
    const dx = event.changedTouches[0].clientX - touch.clientX;
    const dy = event.changedTouches[0].clientY - touch.clientY;
    if (Math.abs(dx) > Math.max(45, Math.abs(dy) * 1.5)) select(current + (dx < 0 ? 1 : -1));
    touch = null;
  });
  window.addEventListener('hashchange', fromHash);
  document.addEventListener('visibilitychange', sync);
  reduced.addEventListener('change', () => { if (reduced.matches) { playing = false; sync(); } });
  about.addEventListener('close', sync);
  find('#about').addEventListener('click', sync);
  controls.hidden = rail.hidden = false;
  message.remove();
  fromHash();
  resize();
  new ResizeObserver(resize).observe(stage);
  sync();
}

loadOrbits().then(start).catch(error => {
  console.error(error);
  message.textContent = 'Could not load the orbits.';
  const retry = document.createElement('button');
  retry.textContent = 'Try again';
  retry.onclick = () => location.reload();
  message.append(retry);
});
