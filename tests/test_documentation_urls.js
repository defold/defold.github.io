// Run against the complete Jekyll site, including optional-front-matter output.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { test } = require('node:test');

const origin = 'https://defold.com';
const sitemap = fs.readFileSync('_site/sitemap.xml', 'utf8');
const html = path => fs.readFileSync('_site' + path + 'index.html', 'utf8');

test('HTML copies use the reader URL and raw Markdown stays available', () => {
	assert.ok(!sitemap.includes('<loc>' + origin + '/llms/'));
	for (const [source, target] of [
		['/llms/manuals/addressing', '/manuals/addressing/'],
		['/llms/examples/movement/3d_fps', '/examples/movement/3d_fps/'],
		['/llms/apis/go-lua', '/ref/go-lua/'],
		['/llms/apis/extension-iap_iap', '/extension-iap/iap_api/']
	]) {
		const canonical = '<link rel="canonical" href="' + origin + target + '">';
		assert.ok(html(source + '/').includes(canonical), source);
		assert.ok(html(target).includes(canonical), target);
		assert.ok(sitemap.includes('<loc>' + origin + target + '</loc>'), target);
		assert.deepEqual(fs.readFileSync('_site' + source + '.md'), fs.readFileSync('.' + source + '.md'));
	}
	for (const path of ['manuals', 'examples', 'apis', 'apis/extension-iac_iac']) {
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
