// Check the final HTML after Jekyll has nested layouts and rendered includes.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { test } = require('node:test');

function page(path) {
	return fs.readFileSync(`_site/${path}index.html`, 'utf8');
}

test('standard, learning, author and API pages expose one main landmark', () => {
	for (const path of ['', 'assets/kenney/', 'authors/kenney-vleugels/', 'manuals/camera/', 'ref/go-lua/', 'examples/sprite/bunnymark/']) {
		const html = page(path);
		assert.equal(html.match(/<main\b/g)?.length, 1, path);
		assert.match(html, /<main\b[^>]*>[\s\S]*?<h1\b[\s\S]*?<\/main>/, path);
	}
});

test('the language menu name starts with its visible language code', () => {
	for (const path of ['', 'ru/']) {
		const menu = page(path).match(/<details class="topnav-mobile-menu topnav-language".*?<\/summary>/s)[0];
		const label = menu.match(/class="topnav-mobile-trigger-label">([^<]+)</)[1];
		const name = menu.match(/aria-label="([^"]+)"/)[1];
		assert.ok(name.startsWith(label), path);
	}
});

test('homepage, asset and example headings do not skip levels', () => {
	for (const path of ['', 'assets/kenney/', 'examples/sprite/bunnymark/']) {
		const main = page(path).match(/<main\b[^>]*>([\s\S]*?)<\/main>/)[1];
		let previous = 0;
		for (const [, level, title] of main.matchAll(/<h([1-6])\b[^>]*>(.*?)<\/h\1>/gs)) {
			assert.ok(Number(level) <= previous + 1, `/${path} skips to h${level} at ${title}`);
			previous = Number(level);
		}
	}
});

test('carousel and pagination labels belong to named groups', () => {
	const home = page('');
	for (const id of ['frontpage-showcase-carousel', 'game-carousel-dots']) {
		const group = home.match(new RegExp(`<div id="${id}"[^>]*>`))[0];
		assert.match(group, /role="group"/);
		assert.match(group, /aria-label="[^"]+"/);
	}
});
