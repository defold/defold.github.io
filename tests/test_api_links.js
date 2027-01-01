// Run after the Jekyll build. Only the optional IAC check makes requests.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { test } = require('node:test');
const vm = require('node:vm');

function built(path) {
	return fs.readFileSync('_site' + path + 'index.html', 'utf8');
}

test('IAC manual, reference and API menu agree on the published URL', async () => {
	const origin = 'https://defold.com';
	const path = '/extension-iac/iac_api/';
	async function read(url) {
		if (!process.env.CHECK_LIVE_IAC) return built(url);
		const response = await fetch(origin + url, { redirect: 'manual', signal: AbortSignal.timeout(15000) });
		assert.equal(response.status, 200, url);
		return response.text();
	}

	const reference = await read(path);
	assert.ok(reference.includes('<link rel="canonical" href="' + origin + path + '">'));
	assert.ok(reference.includes('id="iac.set_listener:self-payload-type"'));
	assert.doesNotMatch(reference, /<meta name="robots" content="noindex/);
	const manual = await read('/extension-iac/');
	assert.ok(manual.includes('https://github.com/defold/extension-iac/archive/master.zip'));
	assert.ok(manual.includes('href="https://github.com/defold/extension-iac/releases"'));
	assert.ok(manual.includes('href="' + path + '"'));
	assert.ok((await read('/ref/gui-lua/')).includes('href="' + path + '"'));
});

test('legacy API redirects preserve queries and function anchors', () => {
	const html = built('/ref/stable/go/');
	const location = new URL('https://defold.com/ref/stable/go/?q=animate#go.animate');
	let destination;
	location.replace = url => { destination = url; };
	vm.runInNewContext(html.match(/<script>([\s\S]*?)<\/script>/)[1], { URL, window: { location } });
	assert.equal(destination, 'https://defold.com/ref/go-lua/?q=animate#go.animate');
	assert.ok(html.includes('content="0; url=/ref/go-lua/"'));
	assert.ok(built('/ref/go-lua/').includes('name="go.animate"'));
});

test('generated symbol links resolve in the same release channel', () => {
	for (const channel of ['', 'beta/', 'alpha/']) {
		const go = built('/ref/' + channel + 'go-lua/');
		assert.ok(go.includes('id="on_input.action"'));
		assert.ok(go.includes('href="#on_input.action"'));
		assert.doesNotMatch(go, /href="\/ref\/on_input/);
		if (!channel) continue;
		const b3d = built('/ref/' + channel + 'b3d-lua/');
		assert.ok(b3d.includes('id="b3d.get_body:url"'));
		assert.ok(b3d.includes('href="#b3d.get_body:url"'));
		assert.doesNotMatch(b3d, /href="\/ref\/b3d#/);
	}
});

test('imported manual links and archived posts resolve directly', () => {
	const logs = built('/manuals/debugging-game-and-system-logs/');
	assert.ok(logs.includes('href="/ref/builtins-lua/?q=pprint#pprint:v"'));
	const article = built('/2023/10/01/How-Defold-works-with-consoles/');
	assert.ok(article.includes('href="https://defold.com/download/"'));
	assert.ok(article.includes('href="https://github.com/defold/defold"'));
	assert.doesNotMatch(built('/2020/08/04/Defold-Newsletter-44/'), /href="[^"]*assets\/defold-colors/);
});

test('links to API pages use the exact published paths', () => {
	// Reading directory entries catches case errors even on a case-insensitive filesystem.
	const targets = new Set();
	for (const file of fs.readdirSync('_site/ref', { recursive: true })) {
		const path = file.replaceAll('\\', '/');
		if (path.endsWith('/index.html')) targets.add('/ref/' + path.replace(/index\.html$/, ''));
	}
	// A local build may fold two differently cased redirect directories into one.
	for (const { from } of require('../_data/legacy_redirects.json')) {
		if (from.startsWith('/ref/')) targets.add(from);
	}

	const sitemap = fs.readFileSync('_site/sitemap.xml', 'utf8');
	const missing = new Set();
	const pages = [...sitemap.matchAll(/<loc>https:\/\/defold\.com([^<]+)<\/loc>/g)].map(match => match[1]);
	assert.ok(pages.includes('/faq/faq/'));
	for (const path of pages) {
		if (!path.endsWith('/')) continue;
		for (const [, href] of built(path).matchAll(/href=["'](?:https?:\/\/defold\.com)?(\/ref\/[^#?"']*)/g)) {
			const target = href.replace(/\/(?:index\.html)?$/, '') + '/';
			if (!targets.has(target)) missing.add(path + ' → ' + href);
		}
	}
	assert.deepEqual([...missing], []);
});
