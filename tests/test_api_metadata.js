// Check the complete Jekyll output so new imports cannot introduce collisions.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { test } = require('node:test');
const references = require('../_data/refindex.json');
const versions = require('../_data/engine_versions.json');

test('canonical API pages have distinct metadata and one main heading', () => {
	const paths = new Map();
	for (const ref of references) {
		// Each extension appears in all channel menus at the same URL.
		paths.set(ref.url + '/', ref.type === 'Extension' ? null : ref.branch);
		const prefix = ref.branch === 'stable' ? '/ref/' : '/ref/' + ref.branch + '/';
		const category = ref.type.replaceAll(' ', '').replace('C++', 'cpp').toLowerCase();
		paths.set(prefix + 'overview_' + category + '/', ref.branch);
	}

	const titles = new Map();
	const descriptions = new Map();
	const sitemap = fs.readFileSync('_site/sitemap.xml', 'utf8');
	assert.ok(paths.size > 0);
	for (const [path, branch] of paths) {
		const html = fs.readFileSync('_site' + path + 'index.html', 'utf8');
		const title = html.match(/<title>([^<]+)<\/title>/)?.[1];
		const description = html.match(/<meta name="description" content="([^"]+)"/)?.[1];
		assert.ok(title && description, path);
		assert.ok(!titles.has(title), path + ' shares a title with ' + titles.get(title));
		assert.ok(!descriptions.has(description), path + ' shares a description with ' + descriptions.get(description));
		titles.set(title, path);
		descriptions.set(description, path);
		assert.doesNotMatch(description, /\[icon:|\]\(https?:|<[^>]+>/, path);
		assert.ok(html.includes('<link rel="canonical" href="https://defold.com' + path + '">'), path);
		assert.ok(sitemap.includes('<loc>https://defold.com' + path + '</loc>'), path);
		if (branch) {
			const channel = branch[0].toUpperCase() + branch.slice(1);
			assert.ok(title.endsWith(versions[branch] + ' (' + channel + ')'), path);
			assert.ok(description.includes(channel + ' ' + versions[branch]), path);
		} else {
			assert.doesNotMatch(title, /\((Stable|Beta|Alpha)\)/, path);
			assert.ok(description.includes(path.split('/')[1]), path);
		}
		const headings = [...html.matchAll(/<h1\b[^>]*>(.*?)<\/h1>/gs)];
		assert.equal(headings.length, 1, path);
		assert.ok(headings[0][1].trim(), path);
	}
});
