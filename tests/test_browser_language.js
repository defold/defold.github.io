const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { test } = require("node:test");
const vm = require("node:vm");

const script = new vm.Script(readFileSync(require.resolve("../js/topnav-language.js"), "utf8"));
const navigation = new vm.Script(readFileSync(require.resolve("../_includes/localize_navigation.js"), "utf8"));

function browserStorage(values) {
	return values && {
		getItem: key => values.get(key),
		setItem: (key, value) => values.set(key, value)
	};
}

// Run the actual menu script with only the browser interfaces it uses.
function visit(languages, { saved, blocked = false, current = "en", path = "/manuals/intro/", hash = "heading", sections, sync = true } = {}) {
	const url = (lang) => new URL(`${lang === "en" ? "" : "/" + (lang === "el" ? "gr" : lang)}${path}`, "https://defold.com");
	const location = url(current);
	location.search = "?q=test";
	location.hash = hash;
	const links = ["en", "ru", "fr", "el", "pl"].map(lang => Object.assign(url(lang), {
		hreflang: lang, dataset: lang === "en" ? {} : { suggestion: lang }
	}));
	const menu = { querySelectorAll: () => links, hasAttribute: () => sync };
	const label = {};
	const link = Object.assign(new URL(location), { querySelector: () => label });
	const events = {};
	const button = { addEventListener: (_, handler) => { events.dismiss = handler; } };
	const suggestion = current === "en" ? {
		querySelector: selector => selector === "a" ? link : button,
		hidden: true
	} : null;
	const addEventListener = (name, handler) => { events[name] = handler; };
	const selector = path.startsWith("/tutorials/") ? {
		options: links.map(a => ({ lang: a.hreflang })),
		selectedIndex: links.findIndex(a => a.hreflang === current),
		get selectedOptions() { return [this.options[this.selectedIndex]]; },
		addEventListener
	} : null;
	const notice = Object.assign(url("en"), { hreflang: "en" });
	const document = {
		documentElement: { lang: current },
		querySelector: selector => selector === ".topnav-language" ? menu : suggestion,
		querySelectorAll: () => [notice],
		getElementById: id => id === "learn-detail-language" ? selector : sections && { textContent: JSON.stringify(sections) },
		addEventListener
	};
	const storage = new Map([["defold-language", saved]]);
	const session = new Map();
	script.runInNewContext({
		window: { addEventListener }, document, location, navigator: { languages, language: "ru-RU" },
		localStorage: blocked ? null : browserStorage(storage), sessionStorage: blocked ? null : browserStorage(session)
	});
	return { link, links, suggestion, label, events, storage, session, location, selector, notice };
}

test("the first available browser language wins, including English", () => {
	assert.equal(visit(["sv-SE", "fr-CA", "ru"]).link.lang, "fr");
	assert.equal(visit(["sv", "en-US", "fr"]).suggestion.hidden, true);
	assert.equal(visit(["sv", "ar"]).suggestion.hidden, true);
	assert.equal(visit([]).link.lang, "ru");
});

test("use the published URL and its native label without redirecting", () => {
	const { link, label, location } = visit(["el-GR"]);
	assert.equal(link.href, "https://defold.com/gr/manuals/intro/?q=test#heading");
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

test("history restores the tutorial sidebar language without overwriting the user's choice", () => {
	for (const persisted of [true, false]) {
		for (const current of ["en", "ru"]) {
			const { selector, events, storage } = visit(["en"], { current, path: "/tutorials/demo/" });
			const urls = selector.options.map(option => option.value);
			selector.selectedIndex = selector.options.findIndex(option => option.lang === "fr");
			events.change();

			events.pageshow({ persisted });
			assert.equal(selector.selectedOptions[0].lang, current);
			assert.equal(storage.get("defold-language"), "fr");
			assert.deepEqual(selector.options.map(option => option.value), urls);
		}
	}
});

test("dismissal lasts for the session and blocked storage is harmless", () => {
	const page = visit(["fr"]);
	page.events.dismiss();
	assert.equal(page.session.get("defold-language-dismissed"), "1");
	page.events.pageshow({ persisted: true });
	assert.equal(page.suggestion.hidden, true);
	const blocked = visit(["ru-RU"], { blocked: true });
	assert.equal(blocked.link.lang, "ru");
	blocked.events.click({ target: { closest: () => blocked.link } });
	blocked.events.dismiss();
	blocked.events.hashchange();
	assert.equal(blocked.suggestion.hidden, true);
});

// English-only pages keep their canonical URL and offer homepage links.
function untranslated(storage, session = new Map(), { parsing = false } = {}) {
	const location = new URL("https://defold.com/assets/?tag=gui");
	const support = Object.assign(new URL("/support", location), { dataset: { navLabel: "support" }, textContent: "Support" });
	const blog = new URL("/blog", location);
	const links = ["en", "ru", "fr"].map(lang => ({
		hreflang: lang, classList: { toggle: (_, active) => { if (active) menu.active = lang; } }
	}));
	const menu = {
		dataset: {}, setAttribute() {}, hasAttribute: () => false,
		querySelector: () => menu, querySelectorAll: () => links
	};
	const header = {
		querySelector: () => menu,
		querySelectorAll: selector => {
			if (selector === "[data-nav-label]") return [support];
			if (selector === "a:not([hreflang])") return [support, blog];
			return [];
		}
	};
	const manuals = [0, 1].map(() => Object.assign(new URL("/manuals?x=1#intro", location), {
		dataset: { learnLabel: "manuals" }, textContent: "Manuals"
	}));
	const learn = { dataset: { learnLabel: "learn" } };
	const apiLogo = new URL("/learn", location);
	const footerLink = new URL("/manuals", location);
	const footer = { querySelectorAll: selector => selector === "a:not([hreflang])" ? [footerLink] : [] };
	const settings = {};
	const title = { dataset: { navLabel: "cookie_title" } };
	const consent = { querySelectorAll: selector => selector === "[data-nav-label]" ? [title] : [] };
	const scroll = { setAttribute() {} };
	const events = {};
	const addEventListener = (name, handler) => { events[name] = handler; };
	const classes = new Set();
	const document = {
		documentElement: { lang: "en", classList: { add: name => classes.add(name), remove: name => classes.delete(name) } },
		addEventListener,
		querySelector: selector => ({ ".topnav-shell": header, footer, "#cookie-consent": consent, "[data-scroll-top]": scroll })[selector],
		querySelectorAll: selector => ({
			"[data-learn-label]": [...manuals, learn], "a[data-nav-link]": [apiLogo], "[data-cookie-settings]": [settings]
		})[selector] || []
	};
	const catalog = {
		en: { labels: { support: "Support", cookie_title: "Analytics cookies", cookie_settings: "Cookie settings" },
			learn: { manuals: "Manuals", learn: "LEARN" }, urls: {} },
		ru: { labels: { support: "Поддержка", cookie_title: "Аналитические файлы cookie", cookie_settings: "Настройки cookie" },
			learn: { manuals: "Руководства", learn: "ОБУЧЕНИЕ" },
			urls: { "/support": "/ru/support/", "/manuals": "/ru/manuals/", "/learn": "/ru/learn/" } },
		fr: { labels: { support: "Assistance" }, learn: { manuals: "Manuels", learn: "APPRENDRE" },
			urls: { "/support": "/fr/support/", "/manuals": "/fr/manuals/" } }
	};
	navigation.runInNewContext({
		window: { DefoldNavigation: catalog, DefoldTheme: { syncButtons() {} }, addEventListener }, document, location,
		localStorage: browserStorage(storage), sessionStorage: browserStorage(session)
	});
	if (!parsing) events.defoldnavigationready?.();
	return { menu, support, blog, document, location, manuals, learn, footerLink, apiLogo, events, classes, consent, settings, title };
}

test("cookie settings and consent follow the tab language on English-only pages", () => {
	const session = new Map([["defold-navigation-language", "ru"]]);
	const page = untranslated(new Map(), session);
	page.events.DOMContentLoaded();
	assert.equal(page.consent.lang, "ru");
	assert.equal(page.title.textContent, "Аналитические файлы cookie");
	assert.equal(page.settings.textContent, "Настройки cookie");
	session.set("defold-navigation-language", "en");
	page.events.pageshow({ persisted: true });
	assert.equal(page.settings.lang, "en");
	assert.equal(page.title.textContent, "Analytics cookies");
	assert.equal(page.settings.textContent, "Cookie settings");
});

test("English-only pages retain the tab's navigation without overriding a saved preference", () => {
	const { storage, session } = visit(["en"], { current: "ru", saved: "fr" });
	const { menu, support, blog, document, location } = untranslated(storage, session);
	assert.equal(menu.active, "ru");
	assert.equal(menu.textContent, "RU");
	assert.equal(support.textContent, "Поддержка");
	assert.equal(support.pathname, "/ru/support/");
	assert.equal(blog.pathname, "/blog");
	assert.equal(document.documentElement.lang, "en");
	assert.equal(location.href, "https://defold.com/assets/?tag=gui");
	assert.equal(storage.get("defold-language"), "fr");
});

test("English-only pages use a saved language in a new tab and tolerate unavailable storage", () => {
	assert.equal(untranslated(new Map([["defold-language", "ru"]])).support.pathname, "/ru/support/");
	assert.equal(untranslated(new Map([["defold-language", "el"]])).support.pathname, "/support");
	assert.equal(untranslated(null, null).support.pathname, "/support");
});

test("streamed menus stay hidden only while waiting for a translation", () => {
	const page = untranslated(new Map([["defold-language", "ru"]]), new Map(), { parsing: true });
	assert.equal(page.classes.has("localizing-navigation"), true);
	page.events.defoldnavigationready();
	assert.equal(page.support.textContent, "Поддержка");
	assert.equal(page.classes.has("localizing-navigation"), false);
	assert.equal(untranslated(null, null, { parsing: true }).classes.size, 0);
});

test("both Learn menus follow the tab language before DOMContentLoaded", () => {
	const page = untranslated(new Map([["defold-language", "ru"]]));
	assert.equal(page.learn.textContent, "ОБУЧЕНИЕ");
	for (const link of page.manuals) {
		assert.equal(link.textContent, "Руководства");
		assert.equal(link.href, "https://defold.com/ru/manuals/?x=1#intro");
	}
});

test("cached pages restore navigation from the original links across language changes", () => {
	const session = new Map();
	const page = untranslated(new Map(), session);
	page.events.DOMContentLoaded?.();
	for (const [lang, label, title, path] of [
		["ru", "Поддержка", "Руководства", "/ru/manuals/"],
		["fr", "Assistance", "Manuels", "/fr/manuals/"],
		["en", "Support", "Manuals", "/manuals"]
	]) {
		session.set("defold-navigation-language", lang);
		page.events.pageshow({ persisted: true });
		assert.equal(page.menu.active, lang);
		assert.equal(page.support.textContent, label);
		assert.equal(page.footerLink.pathname, path);
		assert.equal(page.apiLogo.pathname, lang === "ru" ? "/ru/learn/" : "/learn");
		for (const link of page.manuals) {
			assert.equal(link.textContent, title);
			assert.equal(link.pathname, path);
		}
		assert.equal(page.blog.pathname, "/blog");
		assert.equal(page.document.documentElement.lang, "en");
	}
});

test("reopening Assets avoids a reload but still allows filter resets and new tabs", () => {
	const location = new URL("https://defold.com/assets/");
	let clicks = 0;
	const assets = { pathname: "/assets", addEventListener: (_, click) => { assets.click = click; }, closest: () => null };
	const blog = { pathname: "/blog" };
	const catalog = { querySelector: () => null, querySelectorAll: () => [] };
	const document = {
		addEventListener: (_, ready) => ready(),
		querySelectorAll: selector => selector === "[data-asset-catalog]" ? [catalog] : [assets, blog]
	};
	vm.runInNewContext(readFileSync(require.resolve("../js/asset-portal-filter.js"), "utf8"), {
		document, window: { location, scrollTo() {} }
	});
	const click = { button: 0, preventDefault: () => { clicks++; } };
	assets.click(click);
	assert.equal(clicks, 1);
	assets.click({ ...click, metaKey: true });
	location.search = "?q=gui";
	assets.click(click);
	assert.equal(clicks, 1);
});

test("live filters update copyable language links without modifying homepage fallbacks", () => {
	const { location, events, links, link } = visit(["ru"]);
	location.search = "?tags=ads&q=game";
	location.hash = "";
	events.defoldurlchange();
	assert.equal(links[1].href, "https://defold.com/ru/manuals/intro/?tags=ads&q=game");
	assert.equal(link.href, links[1].href);
	location.search = "";
	events.popstate();
	assert.equal(link.search, "");
	assert.equal(visit(["ru"], { sync: false }).links[1].search, "");
});

test("homepage feature links update the language menu and suggestion after pushState", () => {
	const { location, events, links, link } = visit(["ru"], { path: "/", hash: "" });
	const homepage = readFileSync(require.resolve("../index.html"), "utf8");
	const handlers = {};
	const addEventListener = (name, handler) => { handlers[name] = handler; };
	const pill = { getAttribute: () => "#cross-platform", addEventListener };
	vm.runInNewContext(homepage.match(/<script>([\s\S]*?)<\/script>/)[1], {
		Event,
		document: {
			addEventListener,
			querySelectorAll: () => [pill],
			querySelector: () => ({ scrollIntoView() {} }),
			dispatchEvent: event => events[event.type]?.()
		},
		window: {
			matchMedia: () => ({ matches: true }),
			history: { pushState: (_, title, hash) => { location.hash = hash; } }
		}
	});
	handlers.DOMContentLoaded();
	handlers.click({ preventDefault() {} });
	assert.equal(links[1].href, "https://defold.com/ru/?q=test#cross-platform");
	assert.equal(link.href, links[1].href);
});

test("a shared ID on a different heading level falls back to the matching section", () => {
	const sections = [
		{ languages: ["en"], levels: "12", ids: ["texture-profiles", "texture-profiles-1"] },
		{ languages: ["pl"], levels: "12", ids: ["profile-tekstur", "texture-profiles"] },
		{ languages: ["fr"], levels: "123", ids: ["profils", "texture-profiles", "extra"] }
	];
	const page = { sections, path: "/manuals/texture-profiles/", hash: "texture-profiles" };
	const polish = visit(["en"], { ...page, current: "pl" });
	assert.equal(polish.notice.hash, "#texture-profiles-1");
	const english = visit(["pl"], page);
	assert.equal(english.link.hash, "#profile-tekstur");
	assert.equal(english.links[2].hash, "");
});

test("translated anchors work in both directions in the menu, suggestion, selector and English notice", () => {
	const sections = [
		{ languages: ["en", "fr"], levels: "12", ids: ["intro", "heading"] },
		{ languages: ["ru"], levels: "12", ids: ["введение", "раздел"] },
		{ languages: ["el"], levels: "123", ids: ["intro", "other", "more"] }
	];
	const path = "/tutorials/demo/";
	const { link, location, events, links, selector } = visit(["ru"], { sections, path });
	const translated = "/ru/tutorials/demo/?q=test#" + encodeURIComponent("раздел");
	assert.equal(link.href, "https://defold.com" + translated);
	assert.equal(links[1].href, link.href);
	assert.equal(selector.options[1].value, translated);
	assert.equal(links[2].hash, "#heading");
	assert.equal(links[3].hash, "");
	location.hash = "intro";
	events.hashchange();
	assert.equal(links[3].hash, "#intro");
	assert.equal(decodeURIComponent(link.hash), "#введение");
	const reverse = visit(["en"], { sections, path, current: "ru", hash: "раздел" });
	assert.equal(reverse.notice.href, "https://defold.com/tutorials/demo/?q=test#heading");
	assert.equal(reverse.selector.options[0].value, "/tutorials/demo/?q=test#heading");
});

test("a repeated explicit heading ID cannot target the second section", () => {
	const sections = [
		{ languages: ["en"], levels: "122", ids: ["intro", "max-count", "max-count-1"] },
		{ languages: ["fr"], levels: "122", ids: ["intro", "max-count", "max-count"] },
		{ languages: ["ru"], levels: "122", ids: ["intro", "max-count-1", "max-count-1"] }
	];
	const { link, links } = visit(["fr"], { sections, hash: "max-count-1" });
	assert.equal(link.hash, "");
	assert.equal(links[1].hash, "");
	const reverse = visit(["en"], { sections, current: "ru", hash: "max-count-1" });
	assert.equal(reverse.notice.hash, "#max-count");
});
