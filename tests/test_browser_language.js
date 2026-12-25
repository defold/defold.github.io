const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { test } = require("node:test");
const vm = require("node:vm");

const script = new vm.Script(readFileSync(require.resolve("../js/topnav-language.js"), "utf8"));

// Run the actual menu script with only the browser interfaces it uses.
function visit(languages, { saved, blocked = false } = {}) {
	const location = new URL("https://defold.com/manuals/intro/?q=test#heading");
	const links = ["en", "ru", "fr", "el"].map(lang => ({
		hreflang: lang,
		href: new URL(`/${lang === "el" ? "gr" : lang}/manuals/intro/`, location).href,
		dataset: lang === "en" ? {} : { suggestion: lang }
	}));
	const menu = { querySelectorAll: () => links };
	const label = {};
	const link = Object.assign(new URL(location), { querySelector: () => label });
	const events = {};
	const button = { addEventListener: (_, handler) => { events.dismiss = handler; } };
	const suggestion = {
		querySelector: selector => selector === "a" ? link : button,
		hasAttribute: () => false,
		contains: element => element === link
	};
	const addEventListener = (name, handler) => { events[name] = handler; };
	const document = {
		querySelector: selector => selector === ".topnav-language" ? menu : suggestion,
		getElementById: () => null,
		addEventListener
	};
	const storage = new Map([["defold-language", saved]]);
	const browserStorage = {
		getItem: key => storage.get(key),
		setItem: (key, value) => storage.set(key, value)
	};
	script.runInNewContext({
		window: { addEventListener }, document, location, navigator: { languages, language: "ru-RU" },
		localStorage: blocked ? null : browserStorage, sessionStorage: blocked ? null : browserStorage
	});
	return { link, suggestion, label, events, storage, location };
}

test("the first available browser language wins, including English", () => {
	assert.equal(visit(["sv-SE", "fr-CA", "ru"]).link.lang, "fr");
	assert.equal(visit(["sv", "en-US", "fr"]).suggestion.hidden, true);
	assert.equal(visit(["sv", "ar"]).suggestion.hidden, true);
	assert.equal(visit([]).link.lang, "ru");
});

test("use the published URL and its native label without redirecting", () => {
	const { link, label, location } = visit(["el-GR"]);
	assert.equal(link.href, "https://defold.com/gr/manuals/intro/?q=test");
	assert.equal(label.textContent, "el");
	assert.equal(location.href, "https://defold.com/manuals/intro/?q=test#heading");
});

test("manual choices take priority, including when returning from history", () => {
	const { link, events, storage, suggestion } = visit(["ru"], { saved: "fr" });
	assert.equal(link.lang, "fr");
	storage.clear();
	events.click({ target: { closest: () => link } });
	assert.equal(storage.get("defold-language"), "fr");
	storage.set("defold-language", "en");
	events.pageshow({ persisted: true });
	assert.equal(suggestion.hidden, true);
	assert.equal(visit(["ru"], { saved: "ja" }).suggestion.hidden, true);
});

test("dismissal lasts for the session and blocked storage is harmless", () => {
	const page = visit(["fr"]);
	page.events.dismiss();
	assert.equal(page.storage.get("defold-language-dismissed"), "1");
	page.events.pageshow({ persisted: true });
	assert.equal(page.suggestion.hidden, true);
	const blocked = visit(["ru-RU"], { blocked: true });
	assert.equal(blocked.link.lang, "ru");
	blocked.events.click({ target: { closest: () => blocked.link } });
	blocked.events.dismiss();
	assert.equal(blocked.suggestion.hidden, true);
});
