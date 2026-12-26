// After building with Jekyll, run node --test tests/test_cookie_consent.js
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { test } = require('node:test');
const vm = require('node:vm');

const prompt = fs.readFileSync(require.resolve('../js/cookie-consent.js'), 'utf8');
const preferences = fs.readFileSync(require.resolve('../js/privacy-settings.js'), 'utf8');
const key = 'defold-analytics-consent-v1';
const now = Date.now();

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
	}
});

function element(choice) {
	const target = new EventTarget();
	target.dataset = { cookieChoice: choice };
	target.focus = target.setAttribute = () => {};
	target.click = () => target.dispatchEvent(new Event('click'));
	return target;
}

function loadPage(storage = new Map(), cookies = '', blockPrompt = false) {
	const window = new EventTarget();
	const banner = element(), settings = element(), close = element();
	const accept = element('accepted'), reject = element('rejected');
	const scripts = [], deleted = [];
	const location = { hostname: 'www.defold.com', reloaded: false, reload() { this.reloaded = true; } };
	const document = {
		head: { appendChild: script => scripts.push(script) },
		createElement: () => ({}),
		getElementById: () => banner,
		querySelectorAll: () => [settings],
		get cookie() { return cookies; },
		set cookie(value) { deleted.push(value); }
	};
	banner.querySelector = selector => selector === '.cookie-close' ? close : element();
	banner.querySelectorAll = () => [reject, accept];
	const localStorage = {
		getItem: name => storage.get(name) ?? null,
		setItem: (name, value) => storage.set(name, value),
		removeItem: name => storage.delete(name)
	};
	const context = vm.createContext({
		window, document, location, localStorage, CustomEvent,
		setTimeout: () => {}, clearTimeout: () => {}
	});
	if (!blockPrompt) vm.runInContext(prompt, context);
	vm.runInContext(preferences, context);
	return { window, scripts, banner, settings, close, accept, reject, location, deleted };
}

function assertOff(page) {
	assert.equal(page.window.gtag, undefined);
	assert.equal(page.window.dataLayer, undefined);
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
		JSON.stringify({ choice: 'accepted', time: now - 180 * 86400000 }),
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
		assert.equal(page.scripts.length, 1);
		assert.match(page.scripts[0].src, /gtm\.js\?id=GTM-TK7DKT73$/);
		const consent = page.window.dataLayer[0][2];
		assert.equal(consent.analytics_storage, 'granted');
		for (const field of ['ad_storage', 'ad_user_data', 'ad_personalization']) {
			assert.equal(consent[field], 'denied');
		}
		page.window.gtag('event', 'video_play', {});
		assert.equal(page.window.dataLayer.at(-1)[2].send_to, 'G-09BQGLZ20Q');
	}
});

test('withdrawal stops measurement without reloading open tabs or clearing unrelated cookies', () => {
	const storage = new Map();
	const first = loadPage(storage);
	first.accept.click();
	const other = loadPage(storage, '_ga=old; _ga_09BQGLZ20Q=session; theme=keep');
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
	assert(other.deleted.includes('_ga=; Max-Age=0; Path=/; Domain=defold.com'));
	assert(other.deleted.includes('_ga_09BQGLZ20Q=; Max-Age=0; Path=/'));
	assert(!other.deleted.some(value => value.startsWith('theme=')));
	assertOff(loadPage(storage));
});

test('expired consent stops tracking in place and opt-in resumes without a second container', () => {
	const storage = new Map();
	const page = loadPage(storage);
	page.accept.click();
	storage.set(key, JSON.stringify({ choice: 'accepted', time: now - 180 * 86400000 }));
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
