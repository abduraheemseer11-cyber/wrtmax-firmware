'use strict';
'require baseclass';
'require ui';

/* WrtMax sidebar: fixed top-level order
 * Quick Setup, Dashboard, Status, System, Services, Network, Logout */
return baseclass.extend({
	__init__: function () {
		this.bindToggle();
		ui.menu.load().then(L.bind(this.render, this));
	},

	bindToggle: function () {
		var body = document.body, btn = document.getElementById('wm-toggle'),
		    scrim = document.getElementById('wm-scrim');
		function set(open) {
			body.classList.toggle('wm-nav-open', open);
			btn.setAttribute('aria-expanded', open ? 'true' : 'false');
		}
		btn.addEventListener('click', function () {
			if (window.matchMedia('(min-width: 900px)').matches)
				body.classList.toggle('wm-nav-collapsed');
			else
				set(!body.classList.contains('wm-nav-open'));
		});
		scrim.addEventListener('click', function () { set(false); });
	},

	render: function (tree) {
		var ul = document.getElementById('wm-menu'),
		    path = L.env.dispatchpath || [],
		    admin = tree && tree.children ? tree.children.admin : null,
		    kids = admin ? ui.menu.getChildren(admin) : [],
		    here = path.join('/');

		function link(href, title, active) {
			return E('a', { 'href': href, 'class': active ? 'active' : '' }, [ _(title) ]);
		}
		function leaf(href, title, active) {
			return E('li', { 'class': active ? 'active' : '' }, [ link(href, title, active) ]);
		}

		/* 1-2: custom pages */
		ul.appendChild(leaf(L.url('admin/wrtmax/quicksetup'), 'Quick Setup', here.indexOf('admin/wrtmax/quicksetup') === 0));
		ul.appendChild(leaf(L.url('admin/wrtmax/dashboard'), 'Dashboard', here.indexOf('admin/wrtmax/dashboard') === 0));

		/* 3-6: stock LuCI sections with their sub-pages */
		[ ['status', 'Status'], ['system', 'System'], ['services', 'Services'], ['network', 'Network'] ].forEach(function (s) {
			var node = kids.filter(function (k) { return k.name === s[0]; })[0],
			    open = path[1] === s[0],
			    li = E('li', { 'class': 'wm-group' + (open ? ' open active' : '') }),
			    sub = E('ul', { 'class': 'wm-sub-menu' }),
			    children = node ? ui.menu.getChildren(node) : [];

			var head = E('a', { 'href': '#', 'class': 'wm-group-head' }, [ _(s[1]) ]);
			head.addEventListener('click', function (ev) { ev.preventDefault(); li.classList.toggle('open'); });
			li.appendChild(head);

			children.forEach(function (c) {
				sub.appendChild(leaf(L.url('admin', s[0], c.name), c.title, open && path[2] === c.name));
			});
			if (!children.length) {
				li.classList.add('wm-empty');
				head.setAttribute('href', L.url('admin', s[0]));
			}
			li.appendChild(sub);
			ul.appendChild(li);
		});

		/* 7 */
		ul.appendChild(leaf(L.url('admin/logout'), 'Logout', false));
	}
});
