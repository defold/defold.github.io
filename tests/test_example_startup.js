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
