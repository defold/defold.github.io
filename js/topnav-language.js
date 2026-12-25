(() => {
	const menu = document.querySelector(".topnav-language");
	if (!menu) return;

	const suggestion = document.querySelector(".language-suggestion");
	const preferenceKey = "defold-language";
	const dismissKey = "defold-language-dismissed";

	function rememberLanguage(language) {
		try {
			localStorage.setItem(preferenceKey, language);
		} catch {
			// Language links still work when storage is disabled.
		}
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
		const links = new Map(Array.from(menu.querySelectorAll("a[hreflang]"), link => [link.hreflang.toLowerCase(), link]));
		for (const language of languages) {
			if (!language) continue;
			const tag = language.toLowerCase();
			const base = tag.split("-")[0];
			const match = links.get(tag) || links.get(base);
			if (match) return match;
		}
	}

	function syncSuggestionUrl(link) {
		link.search = location.search;
		// Site pages share IDs. Imported manuals can have translated headings.
		if (suggestion.hasAttribute("data-keep-fragment")) link.hash = location.hash;
	}

	function updateSuggestion() {
		const option = preferredLink();
		suggestion.hidden = !option?.dataset.suggestion;
		if (suggestion.hidden) return;

		const link = suggestion.querySelector("a");
		link.lang = link.hreflang = option.hreflang;
		link.href = option.href;
		syncSuggestionUrl(link);
		link.querySelector("[data-language-label]").textContent = option.dataset.suggestion;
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
		window.addEventListener("pageshow", (event) => {
			if (event.persisted) updateSuggestion();
		});
		window.addEventListener("storage", (event) => {
			if (event.key === preferenceKey) updateSuggestion();
		});
		window.addEventListener("languagechange", updateSuggestion);
	}

	const selector = document.getElementById("learn-detail-language");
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

		// Filters can change the URL without reloading the current page.
		if (suggestion?.contains(choice)) syncSuggestionUrl(choice);
		rememberLanguage(choice.hreflang);
	});
	document.addEventListener("keydown", (event) => {
		if (menu.open && event.key === "Escape") {
			menu.open = false;
			menu.querySelector("summary").focus();
		}
	});
})();
