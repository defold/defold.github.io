// Run against the complete Jekyll site, including optional-front-matter output.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { test } = require('node:test');
const vm = require('node:vm');

const origin = 'https://defold.com';
const sitemap = fs.readFileSync('_site/sitemap.xml', 'utf8');
const html = path => fs.readFileSync('_site' + path + 'index.html', 'utf8');

test('HTML copies use the reader URL and raw Markdown stays available', () => {
	assert.ok(!sitemap.includes('<loc>' + origin + '/llms/'));
	for (const [source, target] of [
		['/llms/manuals/addressing', '/manuals/addressing/'],
		['/llms/manuals/debugging', '/manuals/debugging/'],
		['/llms/manuals/live-update-scripting', '/manuals/live-update-scripting/'],
		['/llms/manuals/extension-iap', '/extension-iap/'],
		['/llms/manuals/extension-fbinstant', '/extension-fbinstant/'],
		['/llms/manuals/extension-websocket', '/extension-websocket/'],
		['/llms/manuals/extension-crazygames/data', '/extension-crazygames/data/'],
		['/llms/examples/movement/3d_fps', '/examples/movement/3d_fps/'],
		['/llms/apis/go-lua', '/ref/go-lua/'],
		['/llms/apis/extension-iac_iac', '/extension-iac/iac_api/'],
		['/llms/apis/extension-iap_iap', '/extension-iap/iap_api/']
	]) {
		const canonical = '<link rel="canonical" href="' + origin + target + '">';
		assert.ok(html(source + '/').includes(canonical), source);
		assert.ok(html(target).includes(canonical), target);
		assert.ok(sitemap.includes('<loc>' + origin + target + '</loc>'), target);
		assert.deepEqual(fs.readFileSync('_site' + source + '.md'), fs.readFileSync('.' + source + '.md'));
	}
	for (const path of ['manuals', 'examples', 'apis']) {
		assert.ok(html('/llms/' + path + '/').includes('name="robots" content="noindex'), path);
	}
});

test('moved manuals use current destinations without entering language menus or search', () => {
	for (const [source, target] of [
		['/manuals/instant-games/', '/extension-fbinstant/'],
		['/ru/manuals/extensions-debugging/', '/ru/manuals/debugging-native-code/']
	]) {
		const page = html(source);
		assert.ok(page.includes('content="0; url=' + target + '"'), source);
		assert.ok(page.includes('data-pagefind-ignore="all"'));
		assert.ok(!page.includes('hreflang='));
		assert.ok(!sitemap.includes('<loc>' + origin + source + '</loc>'));
		assert.ok(sitemap.includes('<loc>' + origin + target + '</loc>'));
	}
	assert.ok(html('/manuals/bundling/').includes('href="/extension-fbinstant/"'));
	assert.ok(html('/assets/facebook/').includes('href="/extension-facebook/"'));
});

test('legacy section redirects preserve queries and point to real headings', () => {
	const entries = require('../_data/legacy_redirects.json').filter(entry => entry.fragment);
	assert.ok(entries.length > 0);
	for (const { from, to, fragment } of entries) {
		const page = html(from);
		assert.ok(html(to).includes('id="' + fragment + '"'), to + '#' + fragment);
		assert.ok(page.includes('rel="canonical" href="' + origin + to + '"'), from);
		assert.ok(page.includes('content="0; url=' + to + '#' + fragment + '"'), from);
		const location = new URL(from + '?q=test#old-section', origin);
		let destination;
		location.replace = url => { destination = url; };
		vm.runInNewContext(page.match(/<script>([\s\S]*?)<\/script>/)[1], { URL, window: { location } });
		assert.equal(destination, origin + to + '?q=test#' + fragment, from);
	}
});

test('Markdown section links reach headings in the rendered guides', () => {
	const links = new Set();
	for (const file of ['llms/manuals.md', 'llms-manuals.txt']) {
		const text = fs.readFileSync(file, 'utf8');
		for (const match of text.matchAll(/\]\(https:\/\/defold\.com(\/llms\/manuals\/[^)#\s]+#[^)\s]+)\)/g)) {
			links.add(match[1]);
		}
	}
	assert.ok(links.size > 0);
	for (const link of links) {
		const url = new URL(link, origin);
		const path = url.pathname.slice(0, -3) + '/';
		assert.ok(html(path).includes('id="' + decodeURIComponent(url.hash.slice(1)) + '"'), link);
	}
});
