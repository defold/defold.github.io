// Run after the full Jekyll build to cover both release packages and library URLs.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { test } = require('node:test');

test('only asset pages with copy buttons load the clipboard script', () => {
	const cases = new Set();
	for (const entry of fs.readdirSync('_site/assets', { withFileTypes: true })) {
		if (!entry.isDirectory()) continue;
		const file = '_site/assets/' + entry.name + '/index.html';
		if (!fs.existsSync(file)) continue;
		const html = fs.readFileSync(file, 'utf8');
		const hasButton = html.includes('data-copy-text=');
		cases.add(hasButton);
		const scripts = html.match(/<script\b[^>]*src="\/js\/asset-detail\.js"[^>]*>/g) || [];
		assert.equal(scripts.length, hasButton ? 1 : 0, file);
		if (hasButton) assert.match(scripts[0], /\bdefer\b/, file);
	}
	assert.equal(cases.size, 2);
});
