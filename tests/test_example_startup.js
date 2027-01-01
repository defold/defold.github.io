// Run against the generated pages, before Pagefind builds its index.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { test } = require('node:test');

const example = fs.readFileSync('_site/examples/sprite/bunnymark/index.html', 'utf8');

test('examples start the game after parsing and keep the canvas in tab order', () => {
	assert.match(example, /<canvas\b[^>]*tabindex="0"/);
	const loader = example.match(/<script\b[^>]*src="dmloader\.js"[^>]*>/g);
	assert.equal(loader?.length, 1);
	assert.match(loader[0], /\bdefer\b/);
	assert.match(loader[0], /onload="EngineLoader\.load\('canvas', 'Defoldexamples'\)"/);
});

test('only examples defer navigation search until use', () => {
	const manual = fs.readFileSync('_site/manuals/camera/index.html', 'utf8');
	for (const tag of [/<link\b[^>]*href="\/_pagefind\/pagefind-component-ui\.css"/,
		/<script\b[^>]*src="\/_pagefind\/pagefind-component-ui\.js"/,
		/<script\b[^>]*src="\/js\/learnnav-pagefind-search\.js/]) {
		assert.doesNotMatch(example, tag);
		assert.match(manual, tag);
	}
	assert.match(example, /<form\b[^>]*action="\/search"[^>]*data-pagefind-nav-search/);
	assert.match(example, /import\("\/js\/learnnav-pagefind-search\.js\?v=\d+"\)/);
});

test('example preloads match the shared engine selected by the bundled loader', () => {
	const hints = /<link\b[^>]*type="application\/wasm"[^>]*>/g;
	for (const { path } of require('../_data/examplesindex.json')) {
		const dir = '_site/examples/' + path + '/';
		const loader = fs.readFileSync(dir + 'dmloader.js', 'utf8');
		const html = fs.readFileSync(dir + 'index.html', 'utf8');
		const links = html.match(hints) || [];
		const wasm = loader.match(/\bwasm_file:\s*"([^"]+)"/)?.[1];
		const threaded = loader.match(/\bwasm_pthread_file:\s*"([^"]+)"/)?.[1];
		if (!wasm || wasm !== threaded) {
			assert.equal(links.length, 0, path);
			continue;
		}
		assert.equal(links.length, 1, path);
		assert.ok(html.indexOf(links[0]) < html.indexOf('</head>'), path);
		assert.equal(links[0].match(/href="([^"]+)"/)?.[1], wasm, path);
		assert.ok(fs.existsSync('_site' + wasm), path);
		for (const attribute of ['rel="preload"', 'as="fetch"', 'crossorigin="anonymous"', 'fetchpriority="low"']) {
			assert.ok(links[0].includes(attribute), path);
		}
	}
	assert.match(example, hints);
	assert.doesNotMatch(fs.readFileSync('_site/manuals/camera/index.html', 'utf8'), hints);
});
