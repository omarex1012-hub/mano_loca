/*
 * uno-gamepad.js — Soporte de mando (Gamepad API) para el juego tipo UNO.
 *
 * Se integra marcando el HTML del juego con atributos data-gp-*:
 *   data-gp-card              en cada carta de la mano del jugador en turno (solo esa mano)
 *   data-gp-action="draw"     botón Robar          -> X
 *   data-gp-action="pass"     botón Pasar          -> X (cuando Robar está desactivado)
 *   data-gp-action="uno"      botón ¡ÚLTIMA!       -> Y
 *   data-gp-action="cancel"   botón Cancelar/Cerrar -> B
 *   data-gp-action="menu"     botón Menú/Pausa     -> Start (opcional)
 *   data-gp-modal             contenedor de un diálogo abierto (selector de color, menú, fin de partida).
 *                             Mientras haya uno visible, el mando navega solo por sus botones.
 *   data-gp-item              elementos navegables extra (botones de menú) cuando no hay cartas.
 *
 * Controles: cruceta o stick izquierdo = moverse, A = tirar/aceptar, X = robar,
 *            Y = ¡ÚLTIMA!, B = cancelar, LB/RB = saltar 5 cartas, Start = menú.
 * Se activa solo al pulsar cualquier botón del mando. Al usar el ratón se oculta el foco.
 * Emite el evento window "gamepadaction" con detail {action} por si el juego quiere escucharlo.
 * API: window.UnoGamepad.enable() / disable() / isActive()
 */
(function () {
  'use strict';
  var BTN = { A: 0, B: 1, X: 2, Y: 3, LB: 4, RB: 5, BACK: 8, START: 9, UP: 12, DOWN: 13, LEFT: 14, RIGHT: 15 };
  var DEADZONE = 0.5, FIRST_REPEAT = 320, REPEAT = 110, JUMP = 5;

  var enabled = true, active = false, focusIdx = 0, lastList = [], focusedEl = null;
  var prev = {}; // estado previo de botones por mando
  var held = { dir: null, since: 0, last: 0 };

  var css = document.createElement('style');
  css.textContent =
    '.gp-focus{outline:4px solid #ffd400!important;outline-offset:3px;box-shadow:0 0 18px 4px rgba(255,212,0,.75)!important;' +
    'transform:translateY(-14px) scale(1.06);transition:transform .08s ease;z-index:50;position:relative}' +
    '.gp-toast{position:fixed;left:50%;bottom:24px;transform:translateX(-50%);background:rgba(0,0,0,.85);color:#fff;' +
    'font:600 15px system-ui,sans-serif;padding:10px 18px;border-radius:999px;z-index:99999;pointer-events:none;transition:opacity .3s}' +
    '.gp-help{position:fixed;right:12px;bottom:12px;background:rgba(0,0,0,.7);color:#fff;font:12px system-ui,sans-serif;' +
    'padding:8px 10px;border-radius:8px;z-index:99998;line-height:1.5;pointer-events:none}';
  (document.head || document.documentElement).appendChild(css);

  function visible(el) {
    if (!el || !el.isConnected) return false;
    if (el.disabled || el.getAttribute('aria-hidden') === 'true') return false;
    var r = el.getBoundingClientRect();
    if (r.width === 0 && r.height === 0) return false;
    var s = getComputedStyle(el);
    return s.visibility !== 'hidden' && s.display !== 'none';
  }
  function topModal() {
    var ms = Array.prototype.filter.call(document.querySelectorAll('[data-gp-modal]'), visible);
    return ms.length ? ms[ms.length - 1] : null;
  }
  function focusables() {
    var m = topModal();
    if (m) return Array.prototype.filter.call(
      m.querySelectorAll('[data-gp-item],[data-gp-card],button,[role=button],a[href],input,select'), visible);
    var cards = Array.prototype.filter.call(document.querySelectorAll('[data-gp-card]'), visible);
    if (cards.length) return cards;
    return Array.prototype.filter.call(document.querySelectorAll('[data-gp-item]'), visible);
  }
  function action(name) {
    var m = topModal(), root = m || document;
    var el = Array.prototype.filter.call(root.querySelectorAll('[data-gp-action="' + name + '"]'), visible)[0];
    if (!el && m && name !== 'cancel') return false; // con un diálogo abierto no se actúa fuera de él
    if (!el && !m) el = Array.prototype.filter.call(document.querySelectorAll('[data-gp-action="' + name + '"]'), visible)[0];
    window.dispatchEvent(new CustomEvent('gamepadaction', { detail: { action: name } }));
    if (el) { el.click(); return true; }
    return false;
  }

  var ctx = null, savedIdx = 0;
  function render() {
    var list = focusables();
    var m = topModal();
    if (m !== ctx) { // cambio de contexto: al abrir un diálogo empieza en su primer botón; al cerrarlo vuelve a la carta
      if (ctx === null) savedIdx = focusIdx;
      focusIdx = m ? 0 : savedIdx;
      if (focusedEl) focusedEl.classList.remove('gp-focus');
      focusedEl = null; ctx = m;
    }
    // Si la lista cambió (carta jugada/robada), conserva el elemento o la posición.
    if (focusedEl && list.indexOf(focusedEl) >= 0) focusIdx = list.indexOf(focusedEl);
    if (focusIdx >= list.length) focusIdx = list.length - 1;
    if (focusIdx < 0) focusIdx = 0;
    var el = active ? list[focusIdx] || null : null;
    if (el !== focusedEl) {
      if (focusedEl) focusedEl.classList.remove('gp-focus');
      if (el) {
        el.classList.add('gp-focus');
        if (el.scrollIntoView) el.scrollIntoView({ block: 'nearest', inline: 'nearest', behavior: 'smooth' });
      }
      focusedEl = el;
    }
    lastList = list;
  }

  function move(delta) {
    var n = lastList.length;
    if (!n) return;
    if (Math.abs(delta) >= JUMP) focusIdx = Math.max(0, Math.min(n - 1, focusIdx + delta)); // salto: se detiene en los bordes
    else focusIdx = (focusIdx + delta + n) % n; // paso a paso: da la vuelta
    if (focusedEl) focusedEl.classList.remove('gp-focus');
    focusedEl = null; // render() toma la nueva posición
    render();
  }

  // A sobre un desplegable pasa a la siguiente opción; sobre un número suma 1 (vuelve al mínimo al pasar del máximo).
  function activateEl(el) {
    var fire = function () { el.dispatchEvent(new Event('input', { bubbles: true })); el.dispatchEvent(new Event('change', { bubbles: true })); };
    if (el.tagName === 'SELECT' && el.options.length) { el.selectedIndex = (el.selectedIndex + 1) % el.options.length; fire(); return; }
    if (el.tagName === 'INPUT' && el.type === 'number') {
      var v = parseInt(el.value, 10), mn = el.min !== '' ? +el.min : 0, mx = el.max !== '' ? +el.max : Infinity;
      v = isNaN(v) ? mn : v + 1; if (v > mx) v = mn; el.value = v; fire(); return;
    }
    if (el.tagName === 'INPUT' && el.type !== 'checkbox' && el.type !== 'radio' && el.type !== 'button') { el.focus(); return; }
    el.click();
  }

  var toastEl, toastT;
  function toast(msg) {
    if (!toastEl) { toastEl = document.createElement('div'); toastEl.className = 'gp-toast'; document.body.appendChild(toastEl); }
    toastEl.textContent = msg; toastEl.style.opacity = '1';
    clearTimeout(toastT); toastT = setTimeout(function () { toastEl.style.opacity = '0'; }, 2200);
  }
  var helpEl;
  function showHelp(on) {
    if (on && !helpEl) {
      helpEl = document.createElement('div'); helpEl.className = 'gp-help';
      helpEl.innerHTML = '🎮 ⬅➡ elegir · A tirar · X robar/pasar · Y ¡ÚLTIMA! · B cancelar · LB/RB ±5';
      document.body.appendChild(helpEl);
    }
    if (helpEl) helpEl.style.display = on ? '' : 'none';
  }
  function activate(gp) {
    if (active) return;
    active = true; showHelp(true);
    toast('🎮 Mando activado' + (gp && gp.id ? ': ' + gp.id.split('(')[0].trim() : ''));
  }
  function deactivate() {
    if (!active) return;
    active = false; showHelp(false);
    if (focusedEl) focusedEl.classList.remove('gp-focus');
    focusedEl = null;
  }
  function rumble(gp, ms) {
    try { if (gp.vibrationActuator) gp.vibrationActuator.playEffect('dual-rumble', { duration: ms, strongMagnitude: .4, weakMagnitude: .6 }); } catch (e) {}
  }

  function pressed(gp, i) { var b = gp.buttons[i]; return !!b && (b.pressed || b.value > 0.5); }
  function dirOf(gp) {
    var ax = gp.axes[0] || 0, ay = gp.axes[1] || 0;
    if (pressed(gp, BTN.LEFT) || ax < -DEADZONE) return 'left';
    if (pressed(gp, BTN.RIGHT) || ax > DEADZONE) return 'right';
    if (pressed(gp, BTN.UP) || ay < -DEADZONE) return 'up';
    if (pressed(gp, BTN.DOWN) || ay > DEADZONE) return 'down';
    return null;
  }

  function tick(now) {
    requestAnimationFrame(tick);
    if (!enabled) return;
    var pads = navigator.getGamepads ? navigator.getGamepads() : [];
    var dir = null, gpDir = null;
    for (var p = 0; p < pads.length; p++) {
      var gp = pads[p];
      if (!gp || !gp.connected) continue;
      var was = prev[gp.index] || [];
      var now_ = gp.buttons.map(function (b) { return b.pressed || b.value > 0.5; });
      var down = function (i) { return now_[i] && !was[i]; };
      var any = now_.some(Boolean);
      if (any && !active) { activate(gp); render(); prev[gp.index] = now_; continue; } // la primera pulsación solo activa
      if (active) {
        if (down(BTN.A)) { render(); if (focusedEl) { activateEl(focusedEl); rumble(gp, 60); } window.dispatchEvent(new CustomEvent('gamepadaction', { detail: { action: 'select' } })); }
        if (down(BTN.X)) { if (!action('draw')) action('pass'); }
        if (down(BTN.Y)) { if (action('uno')) rumble(gp, 150); }
        if (down(BTN.B)) action('cancel');
        if (down(BTN.START)) action('menu');
        if (down(BTN.LB)) { render(); move(-JUMP); }
        if (down(BTN.RB)) { render(); move(JUMP); }
      }
      var d = dirOf(gp);
      if (d && !dir) { dir = d; gpDir = gp; }
      prev[gp.index] = now_;
    }
    if (active) {
      render();
      if (dir) {
        var step = (dir === 'left' || dir === 'up') ? -1 : 1;
        if (held.dir !== dir) { held.dir = dir; held.since = now; held.last = now; move(step); }
        else if (now - held.since > FIRST_REPEAT && now - held.last > REPEAT) { held.last = now; move(step); }
      } else held.dir = null;
    }
  }

  window.addEventListener('gamepadconnected', function (e) { toast('🎮 Mando detectado: pulsa cualquier botón para jugar'); });
  window.addEventListener('gamepaddisconnected', function () { deactivate(); toast('🎮 Mando desconectado'); });
  var mx = null, my = null;
  window.addEventListener('mousemove', function (e) {
    if (mx !== null && (Math.abs(e.clientX - mx) > 6 || Math.abs(e.clientY - my) > 6)) deactivate();
    mx = e.clientX; my = e.clientY;
  });

  window.UnoGamepad = {
    enable: function () { enabled = true; }, disable: function () { enabled = false; deactivate(); },
    isActive: function () { return active; }
  };
  requestAnimationFrame(tick);
})();
