import { drawIcon, loadOrbits, scene, draw2D, unitsPerSecond } from './orbits.js';
import { webgl } from './cinematic.js';
import { drawTreeIcon, drawTree2D, loadNewYear, newYearFrame } from './new-year.js';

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

function start(orbits) {
  const newYear = { id: 'new-year', title: 'New Year' };
  const scenes = [newYear, ...orbits];
  let tree, loading = false, customSpeed = false;
  const controls = find('.controls');
  let canvas = stage.querySelector('canvas'), render;
  let current, elapsed, viewTime, last, frame;
  const fadeDuration = 1500; // milliseconds per half, independent of playback speed
  let fade = fadeDuration;
  let reducedMotion = reduced.matches;
  let playing = !reducedMotion;
  const number = n => String(n).padStart(2, '0');
  // Start with separated stars on the wings and tail of Dragonfly.
  const initial = orbit => orbit.id === 'dragonfly' ? 10019 / orbit.samples : .13;

  function fallback() {
    // A canvas with an existing or lost GL context cannot switch to 2D in place.
    const replacement = canvas.cloneNode();
    canvas.replaceWith(replacement);
    canvas = replacement;
    const ctx = canvas.getContext('2d');
    render = state => state.image ? drawTree2D(ctx, state) : draw2D(ctx, state);
  }
  try {
    render = webgl(canvas);
    canvas.addEventListener('webglcontextlost', () => { fallback(); resize(); }, { once: true });
  } catch {
    fallback();
  }

  const buttons = scenes.map((orbit, i) => {
    const button = document.createElement('button');
    const icon = document.createElement('canvas');
    icon.ariaHidden = 'true';
    button.append(icon, orbit.title);
    button.onclick = () => select(i);
    rail.append(button);
    return button;
  });

  async function prepareTree() {
    message.hidden = false;
    message.textContent = 'Loading New Year…';
    if (loading) return;
    loading = true;
    try {
      tree = await loadNewYear();
    } catch (error) {
      if (scenes[current] !== newYear) return;
      console.warn(error);
      message.textContent = 'Could not load New Year.';
      const retry = document.createElement('button');
      retry.textContent = 'Try again';
      retry.onclick = prepareTree;
      message.append(retry);
      return;
    } finally {
      loading = false;
    }
    if (scenes[current] === newYear) {
      message.hidden = true;
      last = undefined;
      draw();
    }
  }

  function draw() {
    const orbit = scenes[current];
    if (orbit === newYear && !tree) return;
    const state = orbit === newYear
      ? newYearFrame(tree, elapsed, viewTime, canvas.width, canvas.height)
      : scene(orbit, initial(orbit), elapsed, viewTime, canvas.width, canvas.height,
              { reducedMotion });
    const alpha = fade / fadeDuration;
    state.opacity = alpha * alpha * (3 - 2 * alpha);
    try {
      render(state);
    } catch (error) {
      console.warn('Switching to Canvas 2D', error);
      fallback();
      render(state);
    }
  }

  function resize() {
    const { clientWidth: w, clientHeight: h } = canvas;
    // Bound the full-resolution HDR buffer on high-density screens.
    const dpr = Math.min(devicePixelRatio, 2, Math.sqrt(4194304 / (w * h)));
    canvas.width = Math.max(1, Math.round(w * dpr));
    canvas.height = Math.max(1, Math.round(h * dpr));
    const tints = ['#72dcff', '#ffbbdb', '#b59cff', '#e5bdff', '#ff9fbd', '#71bcff', '#f7ce9a', '#efb5cb'];
    buttons.forEach((button, i) => {
      const icon = button.firstChild;
      if (!icon.clientWidth) return;
      icon.width = icon.clientWidth * 2;
      icon.height = icon.clientHeight * 2;
      const orbit = scenes[i];
      if (orbit === newYear) drawTreeIcon(icon.getContext('2d'));
      else drawIcon(icon.getContext('2d'), orbit, initial(orbit), tints[i - 1]);
    });
    layout();
  }

  function layout() {
    const chosen = buttons[current];
    const left = chosen.offsetLeft - (rail.clientWidth - chosen.offsetWidth) / 2;
    rail.scrollLeft = left - rail.offsetLeft;
    draw();
  }

  function select(index, { redraw = true, fadeIn = false } = {}) {
    current = (index + scenes.length) % scenes.length;
    const orbit = scenes[current];
    message.hidden = true;
    if (!customSpeed) speed.value = orbit === newYear ? '2' : '5';
    if (orbit === newYear && !tree) prepareTree();
    elapsed = 0;
    viewTime = 0;
    fade = fadeIn ? 0 : fadeDuration;
    find('h1').textContent = orbit.title;
    find('#count').textContent = orbit === newYear ? 'Loop' : number(current) + ' / ' + number(orbits.length);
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
    if (redraw) layout();
  }

  function fromHash(options) {
    const index = scenes.findIndex(orbit => orbit.id === location.hash.slice(1));
    select(index < 0 ? 1 : index, options);
  }
  function tick(now) {
    // Bound catch-up after a stall while still advancing on slow software renderers.
    const delta = last === undefined ? 0 : Math.max(0, Math.min(250, now - last));
    const orbit = scenes[current];
    const step = delta / 1000 * unitsPerSecond * Number(speed.value);
    last = now;
    if (orbit === newYear) {
      if (tree) {
        elapsed = (elapsed + step) % tree.period;
        viewTime += delta / 1000;
        draw();
      }
      frame = requestAnimationFrame(tick);
      return;
    }
    const period = orbit.period;
    // Scene.advance freezes both clocks during the two halves of an automatic fade.
    if (elapsed >= period) {
      fade = Math.max(0, fade - delta);
    } else if (fade < fadeDuration) {
      fade = Math.min(fadeDuration, fade + delta);
    } else {
      // Accumulate simulation time so a speed change never moves the stars retroactively.
      elapsed = Math.min(period, elapsed + step);
      viewTime += delta / 1000;
    }
    if (elapsed >= period && (fade === 0 || reducedMotion)) {
      select(current === orbits.length ? 1 : current + 1, { fadeIn: !reducedMotion });
    } else {
      draw();
    }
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
    if (document.fullscreenElement && playing && !about.open && !reducedMotion) {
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
    // Pausing at the dark midpoint should still show the selected orbit.
    if (!playing && fade < fadeDuration) {
      fade = fadeDuration;
      draw();
    }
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
  speed.onchange = () => { customSpeed = true; if (pointerSpeed) speed.blur(); };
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
  window.addEventListener('hashchange', () => fromHash());
  document.addEventListener('visibilitychange', sync);
  reduced.addEventListener('change', event => {
    reducedMotion = event.matches;
    if (reducedMotion) {
      playing = false;
      fade = fadeDuration;
      sync();
    }
    draw();
  });
  about.addEventListener('close', sync);
  find('#about').addEventListener('click', sync);
  controls.hidden = rail.hidden = false;
  fromHash({ redraw: false });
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
