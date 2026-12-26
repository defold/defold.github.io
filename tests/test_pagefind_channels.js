const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { test } = require("node:test");

// Load the browser module as ESM without changing the project's module type.
const script = readFileSync(require.resolve("../js/pagefind-channel-filter.js"), "utf8");
const modulePromise = import(`data:text/javascript,${encodeURIComponent(script)}`);

function fieldset(initial = "stable") {
	const listeners = [];
	const inputs = ["stable", "beta", "alpha"].map(value => ({ value, checked: value === initial }));
	return {
		querySelectorAll: () => inputs,
		addEventListener: (name, listener) => {
			if (name === "change") listeners.push(listener);
		},
		select(value) {
			for (const input of inputs) input.checked = input.value === value;
			const target = inputs.find(input => input.checked);
			listeners.forEach(listener => listener({ target }));
		}
	};
}

async function visit(t, lang, search, pageChannel) {
	global.document = {
		documentElement: { lang },
		getElementById: id => id === "search-channel" ? pageChannel : null
	};
	global.window = { location: { search } };
	t.after(() => {
		delete global.document;
		delete global.window;
	});
	return (await modulePromise).createChannelFilter;
}

test("translated navigation preserves a valid channel even when the controls are hidden", async t => {
	const page = fieldset();
	const create = await visit(t, "ru", "?q=sprite&channel=beta", page);
	const nav = fieldset();
	assert.equal(create(nav).getValue(), "beta");
	assert.equal(nav.hidden, true);
	assert.equal(create(page).getValue(), "beta");
});

test("desktop and mobile navigation follow changes to the full search channel", async t => {
	const page = fieldset();
	const create = await visit(t, "en", "?channel=invalid", page);
	const desktop = create(fieldset());
	const full = create(page, () => {});
	const mobile = create(fieldset());
	assert.equal(full.getValue(), "stable");
	assert.equal(desktop.getValue(), "stable");
	page.select("alpha");
	assert.equal(desktop.getValue(), "alpha");
	assert.equal(mobile.getValue(), "alpha");
});

test("API references retain the current branch instead of a channel query parameter", async t => {
	const create = await visit(t, "en", "?channel=alpha", null);
	assert.equal(create(fieldset("beta")).getValue(), "beta");
});
