(() => {
	const menu = document.querySelector(".topnav-language");
	if (!menu) return;

	const suggestion = document.querySelector(".language-suggestion");
	const selector = document.getElementById("learn-detail-language");
	const links = new Map(Array.from(menu.querySelectorAll("a[hreflang]"), link => [link.hreflang.toLowerCase(), link]));
	const preferenceKey = "defold-language";
	const navigationKey = "defold-navigation-language";
	const dismissKey = "defold-language-dismissed";

	function rememberLanguage(language) {
		try {
			localStorage.setItem(preferenceKey, language);
		} catch {
			// Language links still work when storage is disabled.
		}
	}

	// A direct visit to a translation sets this tab's navigation language
	// without changing the visitor's explicit, persistent preference.
	function rememberNavigation() {
		try {
			sessionStorage.setItem(navigationKey, document.documentElement.lang);
		} catch {
			// The static navigation still works without browser storage.
		}
	}

	if (suggestion || document.documentElement.lang !== "en") {
		rememberNavigation();
		window.addEventListener("pageshow", (event) => {
			// History can restore the old form selection even without the back/forward cache.
			if (selector) {
				selector.selectedIndex = [...selector.options].findIndex(option => option.lang === document.documentElement.lang);
			}
			if (!event.persisted) return;
			rememberNavigation();
			if (suggestion) updateSuggestion();
		});
	}

	function preferredLink() {
		let languages = navigator.languages?.length ? navigator.languages : [navigator.language];
		try {
			if (sessionStorage.getItem(dismissKey)) return;
			const preferred = localStorage.getItem(preferenceKey);
			if (preferred) languages = [preferred];
		} catch {
			// Use browser preferences when storage is unavailable.
		}

		// Match published links in browser order, including English. A language
		// tag need not match its URL prefix (e.g. el-GR uses /gr/).
		for (const language of languages) {
			if (!language) continue;
			const tag = language.toLowerCase();
			const base = tag.split("-")[0];
			const match = links.get(tag) || links.get(base);
			if (match) return match;
		}
	}

	function updateSuggestion() {
		const option = preferredLink();
		suggestion.hidden = !option?.dataset.suggestion;
		if (suggestion.hidden) return;

		const link = suggestion.querySelector("a");
		link.lang = link.hreflang = option.hreflang;
		link.href = option.href;
		link.querySelector("[data-language-label]").textContent = option.dataset.suggestion;
	}

	// Only synchronize real siblings. Homepage fallbacks are unrelated to the
	// current URL, and Pagefind maintains its own query and channel parameters.
	if (menu.hasAttribute("data-sync-language-links")) {
		const sections = new Map();
		const index = document.getElementById("language-sections");
		if (index) {
			for (const outline of JSON.parse(index.textContent)) {
				for (const lang of outline.languages) sections.set(lang, outline);
			}
		}
		const source = sections.get(document.documentElement.lang);

		function sectionHash(lang) {
			const target = sections.get(lang);
			if (!location.hash || !source || !target || target === source) return location.hash;
			let id;
			try {
				id = decodeURIComponent(location.hash.slice(1));
			} catch {
				return "";
			}
			const position = source.ids.indexOf(id);
			if (position < 0) return "";
			// A generated ID can name the title in one language and a subsection in another.
			const match = target.ids.indexOf(id);
			if (match >= 0 && source.levels[position] === target.levels[match] &&
				source.ids.lastIndexOf(id) === position && target.ids.lastIndexOf(id) === match) {
				return location.hash;
			}
			// Match by position only when the two outlines have identical nesting.
			if (target.levels !== source.levels) return "";
			// A repeated explicit ID would scroll to its first occurrence.
			const translated = target.ids[position];
			if (target.ids.indexOf(translated) !== position) return "";
			return "#" + encodeURIComponent(translated);
		}

		const extraLinks = document.querySelectorAll(".learn-detail-list-link[hreflang], .sidenote a[hreflang]");
		function syncLanguageLinks() {
			for (const [lang, link] of links) {
				link.search = location.search;
				link.hash = sectionHash(lang);
			}
			for (const link of extraLinks) {
				const sibling = links.get(link.hreflang);
				if (sibling && sibling.pathname === link.pathname) link.href = sibling.href;
			}
			for (const option of selector?.options || []) {
				const sibling = links.get(option.lang);
				if (sibling) option.value = sibling.pathname + sibling.search + sibling.hash;
			}
			if (suggestion && !suggestion.hidden) updateSuggestion();
		}
		syncLanguageLinks();
		// pushState and replaceState don't fire hashchange or popstate.
		document.addEventListener("defoldurlchange", syncLanguageLinks);
		window.addEventListener("hashchange", syncLanguageLinks);
		window.addEventListener("popstate", syncLanguageLinks);
	}

	if (suggestion) {
		suggestion.querySelector("button").addEventListener("click", () => {
			suggestion.hidden = true;
			try {
				sessionStorage.setItem(dismissKey, "1");
			} catch {
				// Dismiss for this page only.
			}
		});
		updateSuggestion();
		window.addEventListener("storage", (event) => {
			if (event.key === preferenceKey) updateSuggestion();
		});
		window.addEventListener("languagechange", updateSuggestion);
	}

	selector?.addEventListener("change", () => rememberLanguage(selector.selectedOptions[0].lang));

	function closeIfOutside(event) {
		if (menu.open && !menu.contains(event.target)) {
			menu.open = false;
		}
	}

	document.addEventListener("focusin", closeIfOutside);
	document.addEventListener("click", (event) => {
		closeIfOutside(event);
		const choice = event.target.closest("a[hreflang]");
		if (!choice || event.defaultPrevented || choice.origin !== location.origin) return;

		rememberLanguage(choice.hreflang);
	});
	document.addEventListener("keydown", (event) => {
		if (menu.open && event.key === "Escape") {
			menu.open = false;
			menu.querySelector("summary").focus();
		}
	});
})();
