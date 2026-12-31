// Read the tab language before the browser starts parsing the menus.
(() => {
	const catalog = window.DefoldNavigation;
	if (!catalog) return;

	function navigationLanguage() {
		try {
			const language = sessionStorage.getItem("defold-navigation-language") || localStorage.getItem("defold-language");
			if (catalog[language]?.labels) return language;
		} catch {
			// The static navigation still works without browser storage.
		}
		return "en";
	}

	// A cached page can switch several times, including back to English.
	// Always resolve from the published path, preserving queries and fragments.
	const originalPaths = new WeakMap();
	let language = navigationLanguage();
	function localizeLink(link) {
		if (link.origin !== location.origin) return;
		if (!originalPaths.has(link)) originalPaths.set(link, link.pathname);
		const original = originalPaths.get(link);
		const path = catalog[language].urls[original.replace(/\/$/, "")] || original;
		if (link.pathname !== path) link.pathname = path;
	}

	function localizeRegion(region) {
		const { labels } = catalog[language];
		region.lang = language;
		for (const element of region.querySelectorAll("[data-nav-label]")) {
			element.textContent = labels[element.dataset.navLabel];
		}
		for (const element of region.querySelectorAll("[data-nav-aria]")) {
			element.setAttribute("aria-label", labels[element.dataset.navAria]);
		}
		for (const link of region.querySelectorAll("a:not([hreflang])")) localizeLink(link);
	}

	function localizeHeader() {
		const { labels, learn } = catalog[language];
		const header = document.querySelector(".topnav-shell");
		localizeRegion(header);
		const menu = header.querySelector(".topnav-language");
		const code = language.toUpperCase();
		menu.querySelector(".topnav-mobile-trigger-label").textContent = code;
		menu.querySelector("summary").setAttribute("aria-label", `${labels.language} (${code})`);
		for (const link of menu.querySelectorAll("a[hreflang]")) {
			link.classList.toggle("active", link.hreflang === language);
		}
		const theme = header.querySelector("[data-theme-toggle]");
		theme.dataset.themeLight = labels.theme_light;
		theme.dataset.themeDark = labels.theme_dark;

		// Leave Pagefind's controls and results tied to the document's index.
		for (const item of document.querySelectorAll("[data-learn-label]")) {
			item.lang = language;
			item.textContent = learn[item.dataset.learnLabel];
			if (item.href) localizeLink(item);
		}
	}

	function localizeContentLinks() {
		const footer = document.querySelector("footer");
		if (footer) localizeRegion(footer);
		const consent = document.querySelector("#cookie-consent");
		if (consent) localizeRegion(consent);
		// The API reference has its own settings button outside the footer.
		for (const button of document.querySelectorAll("[data-cookie-settings]")) {
			button.lang = language;
			button.textContent = catalog[language].labels.cookie_settings;
		}
		for (const link of document.querySelectorAll("a[data-nav-link]")) localizeLink(link);
		const scroll = document.querySelector("[data-scroll-top]");
		scroll.lang = language;
		scroll.title = catalog[language].labels.scroll_top;
		scroll.setAttribute("aria-label", scroll.title);
	}

	if (language !== "en") {
		// The HTML can arrive in chunks. Reveal both menus as soon as they're
		// translated, without waiting for the rest of the page to load.
		document.documentElement.classList.add("localizing-navigation");
		document.addEventListener("defoldnavigationready", () => {
			try {
				localizeHeader();
			} finally {
				document.documentElement.classList.remove("localizing-navigation");
			}
		}, { once: true });
		document.addEventListener("DOMContentLoaded", localizeContentLinks);
	}

	window.addEventListener("pageshow", (event) => {
		if (!event.persisted) return;
		const next = navigationLanguage();
		if (next === language) return;
		language = next;
		localizeHeader();
		localizeContentLinks();
		window.DefoldTheme.syncButtons();
	});
})();
