/* Агент-конструктор v1.1 · живые блоки. Общий скрипт для всех компонентов из priemy/zhivye_bloki/.
   Без сторонних библиотек: прокрутка считается самим скриптом, появление ловит IntersectionObserver,
   плавные переходы — Web Animations API (element.animate) и requestAnimationFrame.
   Без скрипта, в старом браузере и при «уменьшить движение» (prefers-reduced-motion) блок остаётся в конечном виде: ничего не спрятано.
   Блоки ниже первого экрана помечены data-zhivoy="<id блока>". Скрипт помечает отработавший блок data-zhivoy-gotov="1". */
(function () {
  'use strict';
  document.documentElement.classList.add('js');
  var reduce = !!(window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches);
  var hasRAF = typeof window.requestAnimationFrame === 'function';
  var hasIO = typeof window.IntersectionObserver === 'function';
  var canMove = hasRAF && !reduce;
  var blocks = [].slice.call(document.querySelectorAll('[data-zhivoy]'));
  var q = function (root, sel) { return [].slice.call(root.querySelectorAll(sel)); };
  var done = function (el) { el.setAttribute('data-zhivoy-gotov', '1'); };
  var fmt = function (n) { return String(Math.round(n)).replace(/\B(?=(\d{3})+(?!\d))/g, ' '); };
  var clamp = function (v) { return v < 0 ? 0 : v > 1 ? 1 : v; };

  // плавности: те же кривые, что были у анимаций раньше
  var EASE = {
    p2io: function (t) { return t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2; },
    p3o: function (t) { return 1 - Math.pow(1 - t, 3); }
  };
  var CSS_EASE = { p2o: 'cubic-bezier(.25,.46,.45,.94)', p3o: 'cubic-bezier(.215,.61,.355,1)' };

  // число от a до b за dur секунд
  var tween = function (a, b, dur, ease, upd, fin) {
    var t0 = null;
    var step = function (now) {
      if (t0 === null) t0 = now;
      var t = clamp((now - t0) / (dur * 1000));
      upd(a + (b - a) * ease(t));
      if (t < 1) requestAnimationFrame(step); else if (fin) fin();
    };
    requestAnimationFrame(step);
  };
  // цепочка переходов одного числа: [[до, сек], ...]
  var chain = function (a, parts, ease, upd) {
    var i = 0;
    var next = function () { if (i >= parts.length) return; var p = parts[i++]; var from = a; a = p[0]; tween(from, p[0], p[1], ease, upd, next); };
    next();
  };
  // элемент плавно приходит из состояния from в обычное; после — инлайн-стили не остаются
  var appear = function (el, from, dur, ease, delay) {
    if (!el || !canMove || typeof el.animate !== 'function') return;
    var to = {}; Object.keys(from).forEach(function (k) { to[k] = k === 'opacity' ? 1 : k === 'transform' ? 'none' : getComputedStyle(el)[k]; });
    try { el.animate([from, to], { duration: dur * 1000, easing: CSS_EASE[ease] || ease, delay: (delay || 0) * 1000, fill: 'backwards' }); } catch (e) {}
  };
  // один раз, когда верх блока дошёл до доли экрана at (0.8 = «верх на 80% высоты экрана»)
  var onEnter = function (el, at, cb) {
    if (!hasIO) { cb(); return; }
    var io = new IntersectionObserver(function (es) {
      es.forEach(function (e) { if (e.isIntersecting || e.boundingClientRect.top < 0) { io.disconnect(); cb(); } });
    }, { rootMargin: '0px 0px -' + Math.round((1 - at) * 100) + '% 0px', threshold: 0 });
    io.observe(el);
  };
  // доля прокрутки 0…1: старт, когда верх блока на доле экрана a, конец, когда низ блока на доле b; smooth — догоняние в секундах
  var scrub = function (el, a, b, smooth, cb) {
    var cur = null, tgt = 0, running = false, last = 0;
    var calc = function () {
      var r = el.getBoundingClientRect(), vh = window.innerHeight;
      var span = a * vh - b * vh + r.height;
      tgt = span > 0 ? clamp((a * vh - r.top) / span) : (r.top < a * vh ? 1 : 0);
    };
    var loop = function (now) {
      var dt = last ? (now - last) / 1000 : 0.016; last = now;
      if (cur === null) cur = tgt;
      var k = smooth > 0 ? 1 - Math.exp(-dt / (smooth / 3)) : 1;
      cur += (tgt - cur) * k;
      if (Math.abs(tgt - cur) < 0.0005) cur = tgt;
      cb(cur);
      if (cur !== tgt) requestAnimationFrame(loop); else { running = false; last = 0; }
    };
    var kick = function () { calc(); if (!running) { running = true; requestAnimationFrame(loop); } };
    window.addEventListener('scroll', kick, { passive: true });
    window.addEventListener('resize', kick);
    calc(); cur = tgt; cb(cur);
  };
  // линия рисуется на долю p (0…1)
  var draw = function (l, p) {
    var len = l.getTotalLength ? l.getTotalLength() : 0;
    l.style.strokeDasharray = len + ' ' + len; l.style.strokeDashoffset = len * (1 - p);
  };
  var bigMove = function () { return canMove && window.innerWidth > 800; };

  var H = {};

  // 01 · процесс рисуется при прокрутке: закреплённая сцена, линия рисуется, этапы и состояния предмета меняются
  H['process-scroll'] = function (el) {
    var steps = q(el, '[data-step]'), states = q(el, '[data-sostoyanie]'), lines = q(el, '.zb-draw');
    var stageEl = el.querySelector('[data-stage]');
    var n = Math.max(steps.length, 1);
    var show = function (p) {
      var i = Math.min(n - 1, Math.floor(p * n + 0.0001));
      steps.forEach(function (s, k) { s.classList.toggle('is-on', k <= i); });
      states.forEach(function (s, k) { s.classList.toggle('is-on', k === i); });
      if (stageEl) stageEl.textContent = ('0' + (i + 1));
      lines.forEach(function (l) { draw(l, p); });
    };
    if (!bigMove()) { show(1); done(el); return; }
    scrub(el, 0, 1, 0.4, show);
    done(el);
  };

  // 02 · схема связей собирается: разрозненные узлы встают на места, связи прорисовываются
  H['shema-sborka'] = function (el) {
    var nodes = q(el, '[data-uzel]'), links = q(el, '.zb-draw'), caps = q(el, '[data-podpis]');
    var set = function (p) {
      nodes.forEach(function (nd) {
        var dx = parseFloat(nd.getAttribute('data-dx') || 0), dy = parseFloat(nd.getAttribute('data-dy') || 0);
        var k = 1 - p;
        nd.style.transform = 'translate(' + (dx * k) + 'px,' + (dy * k) + 'px) rotate(' + (k * parseFloat(nd.getAttribute('data-rot') || 0)) + 'deg)';
      });
      var a = clamp((p - 0.25) / 0.6);
      links.forEach(function (l) { draw(l, a); });
      var s = p < 0.34 ? 0 : p < 0.7 ? 1 : 2;
      caps.forEach(function (c, i) { c.classList.toggle('is-on', i === s); });
    };
    if (!bigMove()) { set(1); done(el); return; }
    scrub(el, 0, 1, 0.5, set);
    done(el);
  };

  // 03 · «до и после» шторкой: ползунок мышью, пальцем и клавиатурой + показ при первом появлении
  H['do-posle'] = function (el) {
    var box = el.querySelector('.zb-ba') || el;
    var range = box.querySelector('input[type=range]');
    if (!range) { done(el); return; }
    var set = function (v) { box.style.setProperty('--p', v + '%'); };
    set(range.value);
    range.addEventListener('input', function () { set(range.value); });
    var drag = false, touched = false;
    var fromX = function (x) { var r = box.getBoundingClientRect(); var v = Math.max(0, Math.min(100, (x - r.left) / r.width * 100)); range.value = v; set(v); };
    box.addEventListener('pointerdown', function (e) { drag = true; touched = true; fromX(e.clientX); });
    window.addEventListener('pointermove', function (e) { if (drag) fromX(e.clientX); });
    window.addEventListener('pointerup', function () { drag = false; });
    range.addEventListener('keydown', function () { touched = true; });
    if (canMove) {
      onEnter(box, 0.75, function () {
        chain(50, [[82, 0.9], [18, 1.2], [50, 0.8]], EASE.p2io, function (v) { if (!drag && !touched) { range.value = v; set(v); } });
      });
    }
    done(el);
  };

  // 04 · анимированные цифры: один раз доезжают до значения из библиотеки
  H['cifry'] = function (el) {
    var nums = q(el, '[data-count]');
    var run = function (nd) {
      var target = parseFloat(nd.getAttribute('data-count'));
      var pre = nd.getAttribute('data-prefix') || '', suf = nd.getAttribute('data-suffix') || '';
      if (!canMove) { nd.textContent = pre + fmt(target) + suf; return; }
      var start = target > 100 ? Math.max(0, target - Math.round(target * 0.05)) : 0;
      tween(start, target, 1.2, EASE.p3o, function (v) { nd.textContent = pre + fmt(v) + suf; });
    };
    if (canMove) onEnter(el, 0.8, function () { nums.forEach(run); });
    else nums.forEach(run);
    done(el);
  };

  // 05 · путь клиента: линия пути заполняется по прокрутке, точки загораются по очереди
  H['put-klienta'] = function (el) {
    var fill = el.querySelector('.zb-put__fill'), pts = q(el, '[data-tochka]');
    var set = function (p) {
      if (fill) fill.style.transform = (el.classList.contains('zb-put--vert') ? 'scaleY(' : 'scaleX(') + p + ')';
      pts.forEach(function (t, i) { t.classList.toggle('is-on', p >= (i + 0.5) / pts.length || p > 0.98); });
    };
    if (!canMove) { set(1); done(el); return; }
    scrub(el, 0.8, 0.45, 0.3, set);
    done(el);
  };

  // 06 · интерактив услуг: наведение, тап и клавиатура меняют фото, цену и срок
  H['uslugi-interaktiv'] = function (el) {
    var items = q(el, '[data-item]'), view = el.querySelector('[data-view]');
    if (!items.length || !view) { done(el); return; }
    var pick = function (btn) {
      items.forEach(function (b) { b.classList.toggle('is-on', b === btn); b.setAttribute('aria-selected', b === btn ? 'true' : 'false'); });
      var img = view.querySelector('img');
      if (img && btn.getAttribute('data-img')) { img.src = btn.getAttribute('data-img'); img.alt = btn.getAttribute('data-cap') || ''; }
      ['cap', 'price', 'time'].forEach(function (k) { var t = view.querySelector('[data-' + k + ']'); if (t && btn.getAttribute('data-' + k)) t.textContent = btn.getAttribute('data-' + k); });
      appear(view, { opacity: 0.35, transform: 'translateY(8px)' }, 0.35, 'p2o');
    };
    items.forEach(function (b) {
      b.addEventListener('mouseenter', function () { pick(b); });
      b.addEventListener('focus', function () { pick(b); });
      b.addEventListener('click', function () { pick(b); });
    });
    done(el);
  };

  // 07 · программа или путь ученика: модули раскрываются
  H['programma'] = function (el) {
    var mods = q(el, 'details.zb-modul');
    mods.forEach(function (d) {
      var sum = d.querySelector('summary');
      if (!sum) return;
      sum.addEventListener('click', function (e) {
        e.preventDefault();
        mods.forEach(function (o) { if (o !== d) o.open = false; });
        d.open = !d.open;
        if (d.open) appear(d.querySelector('.zb-modul__body'), { opacity: 0, transform: 'translateY(-6px)' }, 0.35, 'p2o');
      });
    });
    done(el);
  };

  // 08 · калькулятор цены: выбор меняет цифру с анимацией
  H['kalkulyator'] = function (el) {
    var out = el.querySelector('[data-out]'), chips = q(el, '[data-from]');
    if (!out || !chips.length) { done(el); return; }
    var cur = parseFloat(chips[0].getAttribute('data-from')) || 0;
    var term = el.querySelector('[data-term]');
    chips.forEach(function (c) {
      c.addEventListener('click', function () {
        chips.forEach(function (o) { o.classList.toggle('is-on', o === c); o.setAttribute('aria-checked', o === c ? 'true' : 'false'); });
        var to = parseFloat(c.getAttribute('data-from')) || 0;
        if (term && c.getAttribute('data-term')) term.textContent = c.getAttribute('data-term');
        if (canMove) { var from = cur; cur = to; tween(from, to, 0.6, EASE.p3o, function (v) { out.textContent = fmt(v); }); }
        else { out.textContent = fmt(to); cur = to; }
      });
    });
    done(el);
  };

  // 09 · тарифы: переключатель «разово / в рассрочку» или «месяц / год»
  H['tarify'] = function (el) {
    var sw = q(el, '[data-tarif-rezhim]'), prices = q(el, '[data-cena-a]');
    sw.forEach(function (b) {
      b.addEventListener('click', function () {
        var mode = b.getAttribute('data-tarif-rezhim');
        sw.forEach(function (o) { o.classList.toggle('is-on', o === b); o.setAttribute('aria-pressed', o === b ? 'true' : 'false'); });
        prices.forEach(function (p) {
          p.textContent = p.getAttribute(mode === 'b' ? 'data-cena-b' : 'data-cena-a');
          appear(p, { opacity: 0, transform: 'translateY(10px)' }, 0.3, 'p2o');
        });
      });
    });
    done(el);
  };

  // 10 · отзывы: крупная цитата переключается стрелками
  H['otzyvy'] = function (el) {
    var qs = q(el, '[data-otzyv]'), prev = el.querySelector('[data-prev]'), next = el.querySelector('[data-next]'), cnt = el.querySelector('[data-schet]');
    if (!qs.length) { done(el); return; }
    var i = 0;
    var show = function (n) {
      i = (n + qs.length) % qs.length;
      qs.forEach(function (x, k) { x.classList.toggle('is-on', k === i); });
      if (cnt) cnt.textContent = '0' + (i + 1);
      appear(qs[i], { opacity: 0, transform: 'translateY(14px)' }, 0.45, 'p2o');
    };
    if (prev) prev.addEventListener('click', function () { show(i - 1); });
    if (next) next.addEventListener('click', function () { show(i + 1); });
    done(el);
  };

  // 11 · вопросы и ответы: открыт один вопрос, знак поворачивается
  H['voprosy'] = function (el) {
    var ds = q(el, 'details');
    ds.forEach(function (d) {
      var s = d.querySelector('summary');
      if (!s) return;
      s.addEventListener('click', function (e) {
        e.preventDefault();
        if (d.open) { d.open = false; return; }
        ds.forEach(function (o) { if (o !== d) o.open = false; });
        d.open = true;
      });
    });
    done(el);
  };

  // 12 · липкий рассказ: текст стоит, картинки рядом меняются
  H['lipkiy-rasskaz'] = function (el) {
    var pics = q(el, '[data-kadr]'), texts = q(el, '[data-tekst]');
    if (!bigMove() || pics.length < 2) { done(el); return; }
    var cur = -1, ticking = false;
    var check = function () {
      ticking = false;
      var line = window.innerHeight * 0.6;
      texts.forEach(function (t, i) {
        var r = t.getBoundingClientRect();
        if (r.top <= line && r.bottom >= line && i !== cur && pics[i]) {
          cur = i; pics.forEach(function (p, k) { p.classList.toggle('is-on', k === i); });
        }
      });
    };
    window.addEventListener('scroll', function () { if (!ticking) { ticking = true; requestAnimationFrame(check); } }, { passive: true });
    check();
    done(el);
  };

  // 13 · горизонтальная лента работ: кнопки и прокрутка вбок
  H['lenta'] = function (el) {
    var track = el.querySelector('.zb-lenta__track');
    if (!track) { done(el); return; }
    var step = function () { var c = track.querySelector('.zb-lenta__item'); return c ? c.getBoundingClientRect().width + 20 : 320; };
    var p = el.querySelector('[data-lenta-prev]'), n = el.querySelector('[data-lenta-next]');
    if (p) p.addEventListener('click', function () { track.scrollBy({ left: -step(), behavior: reduce ? 'auto' : 'smooth' }); });
    if (n) n.addEventListener('click', function () { track.scrollBy({ left: step(), behavior: reduce ? 'auto' : 'smooth' }); });
    done(el);
  };

  // 14 · заголовок по строкам: строки выезжают из-под маски при появлении
  H['stroki'] = function (el) {
    var lines = q(el, '.zb-stroka > span');
    if (!canMove || !hasIO || !lines.length || typeof lines[0].animate !== 'function') { done(el); return; }
    lines.forEach(function (s) { s.style.transform = 'translateY(110%)'; });
    var go = function () {
      lines.forEach(function (s, i) {
        s.style.transform = '';
        try { s.animate([{ transform: 'translateY(110%)' }, { transform: 'none' }], { duration: 800, easing: CSS_EASE.p3o, delay: i * 80, fill: 'backwards' }); } catch (e) {}
      });
    };
    onEnter(el, 0.85, go);
    setTimeout(function () { lines.forEach(function (s) { if (s.style.transform) s.style.transform = ''; }); }, 4000); // страховка: строки видны
    done(el);
  };

  // 15 · кейсы и результаты: карточка раскрывает «было → стало» по нажатию
  H['keysy'] = function (el) {
    var cards = q(el, '[data-keys]');
    cards.forEach(function (c) {
      var b = c.querySelector('[data-keys-knopka]');
      if (!b) return;
      b.addEventListener('click', function () {
        var open = c.classList.toggle('is-open');
        b.setAttribute('aria-expanded', open ? 'true' : 'false');
        if (open) appear(c.querySelector('[data-keys-detali]'), { opacity: 0, transform: 'translateY(-8px)' }, 0.35, 'p2o');
      });
    });
    done(el);
  };

  // 16 · финальная сцена: огромное слово и фото собираются при появлении
  H['final-scena'] = function (el) {
    var word = el.querySelector('[data-slovo]'), ph = el.querySelector('[data-foto]');
    if (!canMove || !hasIO || (word && typeof word.animate !== 'function')) { done(el); return; }
    if (word) { word.style.opacity = '0'; word.style.transform = 'translateX(-8%)'; }
    if (ph) { ph.style.clipPath = 'inset(0 0 100% 0)'; ph.style.transform = 'rotate(-3deg)'; }
    var reveal = function () {
      if (word) {
        word.style.opacity = '1'; word.style.transform = 'none';
        try { word.animate([{ opacity: 0, transform: 'translateX(-8%)' }, { opacity: 1, transform: 'none' }], { duration: 900, easing: CSS_EASE.p3o }); } catch (e) {}
      }
      if (ph) {
        ph.style.clipPath = 'inset(0 0 0% 0)';
        try { ph.animate([{ clipPath: 'inset(0 0 100% 0)' }, { clipPath: 'inset(0 0 0% 0)' }], { duration: 900, easing: CSS_EASE.p3o, delay: 300, fill: 'backwards' }); } catch (e) {}
      }
    };
    onEnter(el, 0.75, reveal);
    setTimeout(function () { if (word && word.style.opacity === '0') reveal(); }, 8000); // страховка
    done(el);
  };

  blocks.forEach(function (el) {
    var id = el.getAttribute('data-zhivoy');
    try { if (H[id]) H[id](el); } catch (e) { done(el); }
  });
  // страховка: через 3 с все блоки помечены отработавшими
  setTimeout(function () { blocks.forEach(done); }, 3000);
})();
