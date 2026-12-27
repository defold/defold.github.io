// Runs immediately after the header, before a long page can paint English links.
(() => {
	let language;
	try {
		language = sessionStorage.getItem("defold-navigation-language") || localStorage.getItem("defold-language");
	} catch {
		return;
	}
	const translation = window.DefoldNavigation?.[language];
	if (!translation?.labels) return;

	const { labels, urls } = translation;
	function localizeLink(link) {
		if (link.origin !== location.origin) return;
		const path = urls[link.pathname.replace(/\/$/, "")];
		if (path) link.pathname = path;
	}

	function localizeRegion(region) {
		region.lang = language;
		for (const element of region.querySelectorAll("[data-nav-label]")) {
			element.textContent = labels[element.dataset.navLabel];
		}
		for (const element of region.querySelectorAll("[data-nav-aria]")) {
			element.setAttribute("aria-label", labels[element.dataset.navAria]);
		}
		for (const link of region.querySelectorAll("a:not([hreflang])")) localizeLink(link);
	}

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

	// The footer and API sidebar occur later in the document.
	document.addEventListener("DOMContentLoaded", () => {
		const footer = document.querySelector("footer");
		if (footer) localizeRegion(footer);
		for (const link of document.querySelectorAll("a[data-nav-link]")) localizeLink(link);
		const scroll = document.querySelector("[data-scroll-top]");
		scroll.lang = language;
		scroll.title = labels.scroll_top;
		scroll.setAttribute("aria-label", scroll.title);
	});
})();
