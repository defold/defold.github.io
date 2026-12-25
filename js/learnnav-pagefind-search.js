const { createChannelFilter, channelLabel } = await import(`./pagefind-channel-filter.js${new URL(import.meta.url).search}`);

(() => {
	const debounceMs = 180;

	const getInstance = (instanceName) => {
		const components = window.PagefindComponents;
		const manager = components && components.getInstanceManager && components.getInstanceManager();
		return manager && manager.getInstance(instanceName);
	};

	const buildSearchUrl = (form, term, channel) => {
		const url = new URL(form.action);
		if (term) {
			url.searchParams.set("q", term);
		}
		if (channel) {
			url.searchParams.set("channel", channel);
		}
		return url.href;
	};

	const initSearch = (form) => {
		if (form.dataset.pagefindNavSearchReady === "true") {
			return true;
		}

		const instanceName = form.getAttribute("data-pagefind-search-instance");
		const input = form.querySelector("[data-pagefind-nav-search-input]");
		const panel = form.querySelector("[data-pagefind-nav-search-panel]");
		const allResultsLink = form.querySelector("[data-pagefind-nav-search-all-results]");
		const channelElement = form.querySelector("[data-pagefind-channel-filter]");
		const instance = getInstance(instanceName);

		if (!input || !panel || !channelElement || !instance) {
			return false;
		}

		form.dataset.pagefindNavSearchReady = "true";
		const translations = form.closest("[data-pagefind-translations]")?.dataset.pagefindTranslations;
		if (translations) instance.setTranslations(JSON.parse(translations));
		const fixedPanel = form.hasAttribute("data-pagefind-fixed-panel");
		if (fixedPanel) {
			// Keep the overlay outside scrolling ancestors that can clip fixed descendants.
			form.id ||= `${instanceName}-form`;
			panel.querySelectorAll("input, select, textarea, button").forEach((control) => {
				control.setAttribute("form", form.id);
			});
			document.body.append(panel);
		}

		input.inputEl = input;
		input.setAttribute("autocomplete", "off");
		input.setAttribute("aria-controls", panel.id);
		input.setAttribute("aria-expanded", "false");
		instance.registerInput(input, { keyboardNavigation: true });

		let searchTimer = null;

		const getTerm = () => input.value.trim();
		const channelFilter = createChannelFilter(channelElement, () => {
			window.clearTimeout(searchTimer);
			triggerSearch();
		});
		const getFilters = () => ({ "API channel": channelLabel(channelFilter.getValue()) });

		const syncFixedPanelPosition = () => {
			if (!fixedPanel || panel.hidden) {
				return;
			}

			const rect = input.getBoundingClientRect();
			const sidebarTop = form.closest(".apimenu")?.getBoundingClientRect().top || 0;
			if (!rect.width || !rect.height || rect.bottom <= Math.max(0, sidebarTop) || rect.top >= window.innerHeight) {
				setPanelOpen(false);
				return;
			}
			const viewportPadding = 16;
			const panelWidth = Math.min(448, window.innerWidth - viewportPadding * 2);
			const align = form.getAttribute("data-pagefind-panel-align") || "left";
			const alignedLeft = align === "right" ? rect.right - panelWidth : rect.left;
			const maxLeft = window.innerWidth - panelWidth - viewportPadding;
			const left = Math.max(viewportPadding, Math.min(alignedLeft, maxLeft));

			panel.style.position = "fixed";
			panel.style.top = `${Math.round(rect.bottom + 8)}px`;
			panel.style.left = `${Math.round(left)}px`;
			panel.style.right = "auto";
			panel.style.width = `${Math.round(panelWidth)}px`;
			panel.style.maxWidth = `calc(100vw - ${viewportPadding * 2}px)`;
		};

		const setPanelOpen = (isOpen) => {
			panel.hidden = !isOpen;
			input.setAttribute("aria-expanded", isOpen ? "true" : "false");
			form.classList.toggle("pagefind-nav-search-open", isOpen);
			if (isOpen) {
				syncFixedPanelPosition();
			}
		};

		const updateAllResultsLink = () => {
			if (allResultsLink) {
				allResultsLink.href = buildSearchUrl(form, getTerm(), channelFilter.getValue());
			}
		};

		const triggerSearch = () => {
			const term = getTerm();
			updateAllResultsLink();

			if (!term) {
				instance.triggerSearch("");
				setPanelOpen(false);
				return;
			}

			setPanelOpen(true);
			channelFilter.updateCounts(term);
			instance.triggerSearchWithFilters(term, getFilters());
		};

		const queueSearch = () => {
			updateAllResultsLink();
			channelFilter.updateCounts(getTerm());
			window.clearTimeout(searchTimer);
			searchTimer = window.setTimeout(triggerSearch, debounceMs);
		};

		input.addEventListener("input", queueSearch);

		input.addEventListener("focus", () => {
			if (getTerm()) {
				// The full search may have changed channels since the panel closed.
				triggerSearch();
			} else {
				instance.triggerLoad();
				updateAllResultsLink();
			}
		});

		input.addEventListener("keydown", (event) => {
			if (event.key === "ArrowDown" && getTerm()) {
				event.preventDefault();
				setPanelOpen(true);
				instance.focusNextResults(input);
			}

			if (event.key === "Escape") {
				window.clearTimeout(searchTimer);
				setPanelOpen(false);
			}
		});

		document.addEventListener("click", (event) => {
			if (!form.contains(event.target) && !panel.contains(event.target)) {
				window.clearTimeout(searchTimer);
				setPanelOpen(false);
			}
		});

		window.addEventListener("resize", syncFixedPanelPosition, { passive: true });
		document.addEventListener("scroll", syncFixedPanelPosition, { passive: true, capture: true });

		form.addEventListener("submit", (event) => {
			// A partial translation may only have an English full-search page.
			if (form.closest("[data-pagefind-inline-results]")) {
				event.preventDefault();
				window.clearTimeout(searchTimer);
				triggerSearch();
				return;
			}
			updateAllResultsLink();
		});

		// The visitor may have typed while the Pagefind modules were loading.
		if (document.activeElement === input && getTerm()) queueSearch();

		return true;
	};

	const init = () => {
		return Array.from(document.querySelectorAll("[data-pagefind-nav-search]")).every(initSearch);
	};

	const initWhenReady = (attemptsLeft = 20) => {
		if (!window.PagefindComponents) {
			if (attemptsLeft > 0) {
				window.setTimeout(() => initWhenReady(attemptsLeft - 1), 50);
			}
			return;
		}

		if (window.customElements && window.customElements.whenDefined && !window.customElements.get("pagefind-results")) {
			window.customElements.whenDefined("pagefind-results").then(() => initWhenReady(attemptsLeft));
			return;
		}

		if (!init() && attemptsLeft > 0) {
			window.setTimeout(() => initWhenReady(attemptsLeft - 1), 50);
		}
	};

	if (document.readyState === "loading") {
		document.addEventListener("DOMContentLoaded", () => initWhenReady(), { once: true });
	} else {
		initWhenReady();
	}
})();
