/* WrtMax UI shell. Keeps Padavan CGI/ASP handlers as the backend while replacing
 * its navigation and visual chrome with a responsive WrtMax interface. */
(function () {
  'use strict';
  var d = document, path = (location.pathname.split('/').pop() || 'index.asp');
  function ready(fn) { if (d.readyState !== 'loading') fn(); else d.addEventListener('DOMContentLoaded', fn); }
  function ensureViewport() {
    var m = d.querySelector('meta[name="viewport"]');
    if (!m) { m = d.createElement('meta'); m.name = 'viewport'; (d.head || d.documentElement).appendChild(m); }
    m.setAttribute('content', 'width=device-width, initial-scale=1, maximum-scale=5, viewport-fit=cover');
  }
  function clean(s) { return (s || '').replace(/\s+/g, ' ').trim(); }
  function hrefOf(a) { var h = a.getAttribute('href') || ''; if (!h || /^(javascript:|#)/i.test(h)) return ''; return h.charAt(0) === '/' ? h : '/' + h; }
  function hideChineseLanguageChoices() {
    d.querySelectorAll('select').forEach(function (sel) {
      var n = ((sel.name || '') + ' ' + (sel.id || '')).toLowerCase();
      if (!/lang|locale|language/.test(n)) return;
      Array.prototype.slice.call(sel.options).forEach(function (o) {
        if (/^(zh|cn|ch|zh-cn|zh_tw)$/i.test(o.value) || /chinese|中文|简体|繁體/i.test(o.text)) o.remove();
      });
    });
  }
  function relaxSSIDValidators() {
    ['validate_string_ssid', 'validate_ssid', 'isSSID', 'is_ssid'].forEach(function (n) {
      if (typeof window[n] === 'function' && !window[n].__wm) {
        var f = function (v) { return true; }; f.__wm = true; window[n] = f;
      }
    });
  }
  function makeItem(label, href, active) {
    var a = d.createElement('a'); a.className = 'wm-nav-link' + (active ? ' active' : '');
    a.href = href; a.textContent = label; a.setAttribute('title', label); return a;
  }
  function collectMenu() {
    var roots = d.querySelectorAll('[class*=nav], [id*=nav], [class*=menu], [id*=menu], header, #TopBanner');
    var candidates = [], seen = {};
    Array.prototype.forEach.call(roots, function (root) {
      if (root.closest && root.closest('#wm-top,#wm-drawer')) return;
      var links = root.querySelectorAll('a[href]');
      if (links.length < 4) return;
      var score = 0;
      Array.prototype.forEach.call(links, function (a) { if (/\.(asp|htm)(\?|$)/i.test(a.getAttribute('href') || '')) score++; });
      if (score >= 4) candidates.push({ root: root, score: score });
    });
    candidates.sort(function (a, b) { return b.score - a.score; });
    if (!candidates.length) return [];
    var root = candidates[0].root, links = root.querySelectorAll('a[href]'), out = [];
    Array.prototype.forEach.call(links, function (a) {
      var h = hrefOf(a), label = clean(a.textContent || a.getAttribute('title'));
      if (!h || !label || !/\.(asp|htm)(\?|$)/i.test(h) || /logout/i.test(label)) return;
      var key = h.toLowerCase(); if (seen[key]) return; seen[key] = true;
      out.push({ label: label, href: h });
    });
    if (out.length >= 4) root.classList.add('wm-stock-nav-hidden');
    return out;
  }
  function categoryFor(label) {
    var s = label.toLowerCase();
    if (/wireless|wifi|wlan|radio|wds|mesh|guest|roam/.test(s)) return 'Wireless';
    if (/wan|lan|dhcp|dns|route|vlan|ethernet|switch|network|nat/.test(s)) return 'Network';
    if (/firewall|filter|security|access|parent|dos|mac/.test(s)) return 'Security';
    if (/system|admin|firmware|upgrade|backup|restore|reboot|time|account|password|usb|service/.test(s)) return 'System';
    if (/log|status|traffic|client|device|monitor|statistic|performance|cpu|memory/.test(s)) return 'Monitoring';
    return 'Other settings';
  }
  ready(function () {
    ensureViewport();
    d.documentElement.classList.add('wrtmax-ui'); d.title = 'WrtMax';
    relaxSSIDValidators(); window.addEventListener('load', relaxSSIDValidators);
    hideChineseLanguageChoices();
    window.addEventListener('load', hideChineseLanguageChoices);
    if (window.MutationObserver) new MutationObserver(hideChineseLanguageChoices).observe(d.documentElement, { childList: true, subtree: true });
    if (/Main_Login/i.test(path) || (d.querySelector('input[type=password]') && !d.querySelector('.navbar'))) {
      d.body.classList.add('wm-login');
      if (!d.querySelector('.wm-logo')) { var logo = d.createElement('img'); logo.src = '/logo.png'; logo.className = 'wm-logo'; logo.alt = 'WrtMax'; d.body.insertBefore(logo, d.body.firstChild); }
      return;
    }
    var lang = (window.WM_I18N && WM_I18N.lang()) || 'en';
    var top = d.createElement('header'); top.id = 'wm-top';
    top.innerHTML = '<button id="wm-btn" type="button" aria-label="Open navigation">☰</button><img src="/logo-small.png" alt=""><strong>WrtMax</strong><span class="wm-top-spacer"></span><span class="wm-lang"><a href="#" data-l="en">EN</a><a href="#" data-l="ar">عربي</a></span>';
    d.body.insertBefore(top, d.body.firstChild);
    top.querySelectorAll('[data-l]').forEach(function (a) { if (a.getAttribute('data-l') === lang) a.classList.add('on'); a.onclick = function (e) { e.preventDefault(); if (window.WM_I18N) WM_I18N.set(a.getAttribute('data-l')); }; });
    var drawer = d.createElement('aside'); drawer.id = 'wm-drawer'; drawer.setAttribute('aria-label', 'WrtMax navigation');
    var scrim = d.createElement('div'); scrim.id = 'wm-scrim'; d.body.appendChild(scrim); d.body.appendChild(drawer);
    var menu = collectMenu();
    var fallback = [
      ['Quick Setup','/QuickSetup.asp','System'], ['Status','/index.asp','Monitoring'],
      ['Wireless settings','/Advanced_Wireless_Content.asp','Wireless'], ['Wireless security','/Advanced_WAdvanced_Content.asp','Wireless'],
      ['LAN settings','/Advanced_LAN_Content.asp','Network'], ['WAN settings','/Advanced_WAN_Content.asp','Network'],
      ['Routing','/Advanced_Route_Content.asp','Network'], ['Firewall','/Advanced_Firewall_Content.asp','Security'],
      ['Access control','/Advanced_AccessControl_Content.asp','Security'], ['Administration','/Advanced_System_Content.asp','System'],
      ['System log','/Main_LogStatus_Content.asp','Monitoring']
    ];
    if (!menu.length) menu = fallback.map(function (x) { return { label:x[0], href:x[1], group:x[2] }; });
    menu.unshift({ label: 'Quick Setup', href: '/QuickSetup.asp', group: 'Getting started' });
    var groups = {}, order = [];
    menu.forEach(function (m) { var g = m.group || categoryFor(m.label); if (!groups[g]) { groups[g] = []; order.push(g); } if (!groups[g].some(function (x) { return x.href === m.href; })) groups[g].push(m); });
    var brand = d.createElement('div'); brand.className = 'wm-drawer-brand'; brand.innerHTML = '<img src="/logo-small.png" alt=""><div><b>WrtMax</b><small>Network management</small></div>'; drawer.appendChild(brand);
    order.forEach(function (g, idx) {
      var section = d.createElement('section'); section.className = 'wm-nav-group';
      var heading = d.createElement('button'); heading.type = 'button'; heading.className = 'wm-nav-heading'; heading.innerHTML = '<span>' + g + '</span><span class="wm-chevron">⌄</span>';
      var list = d.createElement('div'); list.className = 'wm-nav-items';
      groups[g].forEach(function (m) { var active = m.href.split('?')[0].replace(/^\//,'') === path; list.appendChild(makeItem(m.label, m.href, active)); });
      heading.onclick = function () { section.classList.toggle('collapsed'); };
      section.appendChild(heading); section.appendChild(list); drawer.appendChild(section);
    });
    drawer.appendChild(makeItem('Log out', '/Logout.asp', false));
    function toggle(force) { var open = typeof force === 'boolean' ? force : !drawer.classList.contains('open'); drawer.classList.toggle('open', open); scrim.classList.toggle('open', open); d.body.classList.toggle('wm-menu-open', open); }
    d.getElementById('wm-btn').onclick = function () { toggle(); }; scrim.onclick = function () { toggle(false); };
    /* Keep the drawer closed on all screen sizes; the hamburger opens it. */
    d.addEventListener('keydown', function (e) { if (e.key === 'Escape') toggle(false); });
    d.querySelectorAll('.footer,#footer,.model-name,.brand img,#logo,#Logo,#TopBanner,#topbanner,.navbar-brand,.header-logo,[class*=padavan i],[id*=padavan i]').forEach(function (n) { n.classList.add('wm-hidden-chrome'); });
    d.querySelectorAll('img').forEach(function (img) {
      var sig = ((img.getAttribute('src') || '') + ' ' + (img.getAttribute('alt') || '') + ' ' + (img.getAttribute('title') || '')).toLowerCase();
      if (/padavan|asus|rt-n56u/.test(sig)) img.classList.add('wm-hidden-chrome');
    });
    d.querySelectorAll('a,span,div,h1,h2').forEach(function (n) {
      if (n.children.length > 3) return;
      var t = clean(n.textContent).toLowerCase();
      if (/^(padavan|padavan firmware|asus router)$/.test(t)) n.classList.add('wm-hidden-chrome');
    });
    if (window.WM_I18N) WM_I18N.init();
  });
})();
