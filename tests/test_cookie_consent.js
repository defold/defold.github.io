// After building with Jekyll, run node --test tests/test_cookie_consent.js
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { test } = require('node:test');
const vm = require('node:vm');

const prompt = fs.readFileSync(require.resolve('../js/cookie-consent.js'), 'utf8');
const preferences = fs.readFileSync(require.resolve('../js/privacy-settings.js'), 'utf8');
const key = 'defold-analytics-consent-v1';
const now = Date.now();
const lifetime = 180 * 86400000;

test('built pages have controls and no automatic analytics or external frames', () => {
	for (const path of ['', 'privacy-policy/', 'ref/go-lua/', 'showcase/', 'newsletter/', 'download/', 'tutorials/level-complete/']) {
		const html = fs.readFileSync(`_site/${path}index.html`, 'utf8');
		assert.match(html, /id="cookie-consent"/);
		assert.match(html, /data-cookie-settings/);
		assert.match(html, /src="\/js\/cookie-consent\.js" defer[\s\S]*src="\/js\/privacy-settings\.js" defer/);
		assert.doesNotMatch(html, /googletagmanager\.com|google-analytics\.com|hotjar\.com/);
		const active = html.replace(/<template>.*?<\/template>/gs, '');
		assert.doesNotMatch(active, /<iframe\b[^>]*\bsrc=["']https?:/i);
		if (html.includes('<iframe')) {
			assert.match(html, /class="external-embed"/);
			assert.match(html, /src="\/js\/external-embeds\.js"/);
		}
		if (path === 'showcase/' || path === 'tutorials/level-complete/') {
			const video = html.match(/<template><iframe\b[^>]*\bsrc="https:\/\/www\.youtube(?:-nocookie)?\.com\/embed\/([\w-]{11})/);
			assert.ok(video, path);
			assert.ok(active.includes(`href="https://www.youtube.com/watch?v=${video[1]}"`), path);
		}
	}
});

function element(choice) {
	const target = new EventTarget();
	target.dataset = { cookieChoice: choice };
	target.style = { setProperty(name, value) { this[name] = value; } };
	target.focus = target.setAttribute = () => {};
	target.click = () => target.dispatchEvent(new Event('click'));
	return target;
}

function loadPage(storage = new Map(), cookies = '', blockPrompt = false, suggestion = null) {
	const window = new EventTarget();
	const banner = element(), settings = element(), close = element();
	const documentElement = element();
	window.ResizeObserver = class {
		constructor(callback) { this.callback = callback; }
		observe(target) { target.resize = this.callback; }
	};
	const accept = element('accepted'), reject = element('rejected');
	const statuses = ['accepted', 'rejected'].map(cookieStatus => ({ dataset: { cookieStatus } }));
	const preloads = [], scripts = [], deleted = [];
	const clock = { now };
	const location = { hostname: 'www.defold.com', reloaded: false, reload() { this.reloaded = true; } };
	const document = {
		documentElement,
		querySelector: selector => selector === '.language-suggestion' ? suggestion : null,
		head: { appendChild: node => (node.tagName === 'link' ? preloads : scripts).push(node) },
		createElement: tagName => ({ tagName }),
		getElementById: () => banner,
		querySelectorAll: () => [settings],
		get cookie() { return cookies; },
		set cookie(value) { deleted.push(value); }
	};
	banner.querySelector = selector => selector === '.cookie-close' ? close : element();
	banner.querySelectorAll = selector => selector === '[data-cookie-status]' ? statuses : [reject, accept];
	const localStorage = {
		getItem: name => storage.get(name) ?? null,
		setItem: (name, value) => storage.set(name, value),
		removeItem: name => storage.delete(name)
	};
	const context = vm.createContext({
		window, document, location, localStorage, CustomEvent,
		ResizeObserver: window.ResizeObserver,
		Date: class extends Date { static now() { return clock.now; } },
		setTimeout: () => {}, clearTimeout: () => {}
	});
	if (!blockPrompt) vm.runInContext(prompt, context);
	vm.runInContext(preferences, context);
	return { window, documentElement, preloads, scripts, banner, settings, close, accept, reject, statuses, location, deleted, clock };
}

test('banner resize updates scroll clearance with and without a language suggestion', () => {
	for (const suggestion of [null, element()]) {
		const { banner, documentElement } = loadPage(new Map(), '', false, suggestion);
		for (const height of [190, 245, 0]) {
			banner.offsetHeight = height;
			banner.resize();
			assert.equal(documentElement.style['--cookie-banner-height'], height + 'px');
			if (suggestion) assert.equal(suggestion.style['--cookie-banner-height'], height + 'px');
		}
	}
});

test('only the localized status for the current choice is shown in settings', () => {
	const page = loadPage();
	const visible = () => page.statuses.filter(status => !status.hidden).map(status => status.dataset.cookieStatus);
	assert.deepEqual(visible(), []);
	page.reject.click();
	page.settings.click();
	assert.deepEqual(visible(), ['rejected']);
	page.accept.click();
	page.settings.click();
	assert.deepEqual(visible(), ['accepted']);
});

function assertOff(page, preloads = 0) {
	assert.equal(page.window.gtag, undefined);
	assert.equal(page.window.dataLayer, undefined);
	assert.equal(page.preloads.length, preloads);
	assert.equal(page.scripts.length, 0);
}

test('blocking the automatic prompt leaves manual choices available and analytics off', () => {
	const storage = new Map();
	const first = loadPage(storage, '', true);
	assert.equal(first.banner.hidden, true);
	assert.equal(first.settings.hidden, false);
	first.settings.click();
	assert.equal(first.banner.hidden, false);
	first.accept.click();
	assertOff(first);
	const next = loadPage(storage, '', true);
	assertOff(next);
	next.settings.click();
	next.reject.click();
	assert.equal(JSON.parse(storage.get(key)).choice, 'rejected');
	assertOff(loadPage(storage));
});

test('no choice, dismissal, invalid and expired choices never start or queue analytics', () => {
	for (const saved of [null, 'bad json', '{}', JSON.stringify({ choice: 'accepted' }),
		JSON.stringify({ choice: 'accepted', time: now - lifetime }),
		JSON.stringify({ choice: 'accepted', time: now + 86400000 })]) {
		const page = loadPage(new Map([[key, saved]]));
		assert.equal(page.banner.hidden, false);
		page.close.click();
		assertOff(page);
	}
	const blocked = loadPage(null);
	blocked.reject.click();
	assertOff(blocked);
});

test('both decisions persist and only opt-in loads GTM, once, with ads disabled', () => {
	const storage = new Map();
	const first = loadPage(storage);
	first.reject.click();
	assertOff(first);
	const next = loadPage(storage);
	assertOff(next);
	assert.equal(next.banner.hidden, true);
	next.settings.click();
	assert.equal(next.banner.hidden, false);
	next.accept.click();
	next.settings.click();
	next.accept.click();
	for (const page of [next, loadPage(storage)]) {
		assert.equal(page.banner.hidden, true);
		assert.equal(page.preloads.length, 1);
		assert.equal(page.scripts.length, 0);
		page.window.gtag('event', 'game_impression', {});
		const preload = page.preloads[0];
		assert.equal(preload.rel, 'preload');
		assert.equal(preload.as, 'script');
		assert.match(preload.href, /gtm\.js\?id=GTM-TK7DKT73$/);
		preload.onload();
		assert.equal(page.scripts.length, 1);
		assert.equal(page.scripts[0].src, preload.href);
		assert.equal(page.window.dataLayer.at(-1)[1], 'game_impression');
		const consent = page.window.dataLayer[0][2];
		assert.equal(consent.analytics_storage, 'granted');
		for (const field of ['ad_storage', 'ad_user_data', 'ad_personalization']) {
			assert.equal(consent[field], 'denied');
		}
		page.window.gtag('event', 'video_play', {});
		assert.equal(page.window.dataLayer.at(-1)[2].send_to, 'G-09BQGLZ20Q');
	}
});

test('a late GTM response cannot start Analytics after withdrawal or expiry', () => {
	const page = loadPage();
	page.accept.click();
	page.window.gtag('event', 'game_impression', {});
	page.settings.click();
	page.reject.click();
	assertOff(page, 1);
	page.preloads[0].onload();
	assertOff(page, 1);

	page.settings.click();
	page.accept.click();
	page.preloads.at(-1).onload();
	assert.equal(page.scripts.length, 1);
	assert(!page.window.dataLayer.some(command => command[1] === 'game_impression'));

	const expiring = loadPage();
	expiring.accept.click();
	expiring.clock.now += lifetime;
	expiring.preloads[0].onload();
	assertOff(expiring, 1);
});

test('a failed download discards queued events and allows a later retry', () => {
	const page = loadPage();
	page.accept.click();
	page.window.gtag('event', 'game_impression', {});
	page.preloads[0].onerror();
	assertOff(page, 1);
	page.settings.click();
	page.accept.click();
	page.preloads[1].onload();
	assert.equal(page.scripts.length, 1);
	assert(!page.window.dataLayer.some(command => command[1] === 'game_impression'));
});

test('GA cookies have the saved deadline even if GTM loads late, until the visitor renews', () => {
	const deadline = now + 12000;
	const page = loadPage(new Map([[key, JSON.stringify({ choice: 'accepted', time: deadline - lifetime })]]));
	page.clock.now += 4000;
	page.preloads[0].onload();
	const config = page.window.dataLayer.find(command => command[0] === 'set')[1];
	assert.equal(config.cookie_prefix, 'defold');
	assert.equal(config.cookie_expires, 0);
	assert.equal(config.cookie_flags, 'Expires=' + new Date(deadline).toUTCString());

	page.settings.click();
	page.accept.click();
	const update = page.window.dataLayer.findLast(command => command[0] === 'set');
	assert.equal(update[1], 'cookie_flags');
	assert.equal(update[2], 'Expires=' + new Date(page.clock.now + lifetime).toUTCString());
	assert.equal(page.scripts.length, 1);
});

test('visiting without consent preserves the forum client and session cookies', () => {
	const cookies = '_ga=shared; _ga_47F315E60M=forum; _gid=other; _ga_09BQGLZ20Q=legacy';
	const storage = new Map();
	const page = loadPage(storage, cookies);
	page.reject.click();
	for (const visit of [page, loadPage(storage, cookies)]) {
		assertOff(visit);
		assert(visit.deleted.includes('_ga_09BQGLZ20Q=; Max-Age=0; Path=/'));
		assert(visit.deleted.every(value => value.startsWith('_ga_09BQGLZ20Q=')));
	}
});

test('withdrawal stops measurement without reloading open tabs or clearing unrelated cookies', () => {
	const storage = new Map();
	const first = loadPage(storage);
	first.accept.click();
	first.preloads[0].onload();
	const other = loadPage(storage, 'defold_ga=client; defold_ga_09BQGLZ20Q=session; _ga=shared; _ga_47F315E60M=forum; theme=keep');
	other.preloads[0].onload();
	first.settings.click();
	first.reject.click();
	other.window.dispatchEvent(Object.assign(new Event('storage'), { key }));
	for (const page of [first, other]) {
		assert.equal(page.window['ga-disable-G-09BQGLZ20Q'], true);
		assert.equal(page.location.reloaded, false);
		assert.equal(page.banner.hidden, true);
		assert.equal(page.window.dataLayer.at(-1)[2].analytics_storage, 'denied');
		const count = page.window.dataLayer.length;
		page.window.gtag('event', 'video_play', {});
		assert.equal(page.window.dataLayer.length, count);
	}
	assert(other.deleted.includes('defold_ga=; Max-Age=0; Path=/; Domain=defold.com'));
	assert(other.deleted.includes('defold_ga_09BQGLZ20Q=; Max-Age=0; Path=/'));
	assert(other.deleted.every(value => value.startsWith('defold_ga')));
	assertOff(loadPage(storage));
});

test('expired consent stops tracking in place and opt-in resumes without a second container', () => {
	const storage = new Map();
	const page = loadPage(storage);
	page.accept.click();
	page.preloads[0].onload();
	storage.set(key, JSON.stringify({ choice: 'accepted', time: now - lifetime }));
	page.window.dispatchEvent(Object.assign(new Event('pageshow'), { persisted: true }));
	assert.equal(page.banner.hidden, false);
	assert.equal(page.window['ga-disable-G-09BQGLZ20Q'], true);
	page.accept.click();
	assert.equal(page.location.reloaded, false);
	assert.equal(page.window['ga-disable-G-09BQGLZ20Q'], false);
	assert.equal(page.window.dataLayer.at(-1)[2].analytics_storage, 'granted');
	assert.equal(page.scripts.length, 1);
	page.window.gtag('event', 'video_play', {});
	assert.equal(page.window.dataLayer.at(-1)[1], 'video_play');
});
