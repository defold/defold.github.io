(() => {
	const normalize = (value) =>
		(value || "")
			.toString()
			.toLowerCase()
			.trim();

	const normalizeTag = (value) => {
		return normalize(value).replace(/\s+/g, "");
	};

	const parseTags = (value) =>
		(value || "")
			.split("|")
			.map(normalizeTag)
			.filter(Boolean);

	const trackEvent = (name, params) => {
		const payload = {
			...(params || {}),
			page_path: window.location.pathname
		};

		if (typeof window.gtag === "function") {
			window.gtag("event", name, payload);
			return;
		}

		if (Array.isArray(window.dataLayer)) {
			window.dataLayer.push({ event: name, ...payload });
		}
	};

	const getTagLabel = (button, fallback) => {
		if (!button) {
			return fallback;
		}

		return button.dataset.assetTagLabel || fallback;
	};

	const findTagButton = (tagButtons, tag) =>
		tagButtons.find((button) => normalizeTag(button.dataset.assetTag) === tag);

	document.addEventListener("DOMContentLoaded", () => {
		const catalogs = Array.from(document.querySelectorAll("[data-asset-catalog]"));
		if (!catalogs.length) {
			return;
		}

		// Reopening the unfiltered portal should not reload every asset card.
		// Keep normal navigation when the link clears filters or opens a new tab.
		const path = window.location.pathname.replace(/\/$/, "");
		for (const link of document.querySelectorAll(".topnav-main-links a, .topnav-mobile a")) {
			if (link.pathname.replace(/\/$/, "") !== path) continue;
			link.addEventListener("click", (event) => {
				if (event.defaultPrevented || event.button !== 0 || event.metaKey || event.ctrlKey ||
					event.shiftKey || event.altKey || window.location.search || window.location.hash) return;
				event.preventDefault();
				link.closest("details")?.removeAttribute("open");
				window.scrollTo(0, 0);
			});
		}

		catalogs.forEach((catalog) => {
			const filterToggle = catalog.querySelector("[data-asset-filter-toggle]");
			const filterPanel = catalog.querySelector("[data-asset-filter-panel]");
			const grid = catalog.querySelector("[data-asset-grid]");
			const searchInput = catalog.querySelector("[data-asset-search]");
			const titleEl = catalog.querySelector("[data-asset-results-title]");
			const summaryEl = catalog.querySelector("[data-asset-results-summary]");
			const items = Array.from(catalog.querySelectorAll("[data-asset-item='true']"));
			const tagButtons = Array.from(catalog.querySelectorAll("[data-asset-tag]"));
			const sortButtons = Array.from(catalog.querySelectorAll("[data-asset-sort]"));

			if (!grid || !items.length || !tagButtons.length || !sortButtons.length) {
				return;
			}

			if (filterToggle && filterPanel) {
				const desktopQuery = window.matchMedia("(min-width: 981px)");
				let mobileExpanded = false;

				const syncFilterPanel = () => {
					if (desktopQuery.matches) {
						filterPanel.hidden = false;
						filterToggle.setAttribute("aria-expanded", "true");
						return;
					}

					filterPanel.hidden = !mobileExpanded;
					filterToggle.setAttribute("aria-expanded", mobileExpanded ? "true" : "false");
				};

				filterToggle.addEventListener("click", () => {
					if (desktopQuery.matches) {
						return;
					}

					mobileExpanded = !mobileExpanded;
					syncFilterPanel();
				});

				if (typeof desktopQuery.addEventListener === "function") {
					desktopQuery.addEventListener("change", syncFilterPanel);
				} else if (typeof desktopQuery.addListener === "function") {
					desktopQuery.addListener(syncFilterPanel);
				}

				syncFilterPanel();
			}

			const totalCount = items.length;
			const defaultTitle = catalog.dataset.defaultTitle || "All assets";
			const initialTag = normalizeTag(catalog.dataset.initialTag) || "all";
			const initialSort = normalize(catalog.dataset.initialSort) === "timestamp" ? "timestamp" : "stars";
			let selectedTag = initialTag;
			let sortOrder = initialSort;

			if (!findTagButton(tagButtons, selectedTag)) {
				selectedTag = "all";
			}

			const readUrlState = () => {
				const params = new URLSearchParams(window.location.search);
				const urlTag = params.get("tag");
				const urlSort = params.get("sort");

				selectedTag = urlTag === null ? initialTag : normalizeTag(urlTag) || "all";
				if (!findTagButton(tagButtons, selectedTag)) {
					selectedTag = "all";
				}

				sortOrder = urlSort === null
					? initialSort
					: urlSort === "timestamp" ? "timestamp" : "stars";

				if (searchInput) {
					searchInput.value = params.get("q") || "";
				}
			};

			const syncUrl = () => {
				const params = new URLSearchParams(window.location.search);
				const query = (searchInput?.value || "").trim();

				if (query) {
					params.set("q", query);
				} else {
					params.delete("q");
				}

				if (selectedTag !== initialTag) {
					params.set("tag", selectedTag);
				} else {
					params.delete("tag");
				}

				if (sortOrder !== initialSort) {
					params.set("sort", sortOrder);
				} else {
					params.delete("sort");
				}

				const search = params.toString();
				const nextUrl = `${window.location.pathname}${search ? `?${search}` : ""}${window.location.hash}`;
				window.history.replaceState(window.history.state, "", nextUrl);
			};

			const sortItems = () => {
				const ordered = [...items].sort((a, b) => {
					const metricA = Number.parseFloat(a.dataset[`asset${sortOrder === "timestamp" ? "Timestamp" : "Stars"}`] || "0");
					const metricB = Number.parseFloat(b.dataset[`asset${sortOrder === "timestamp" ? "Timestamp" : "Stars"}`] || "0");
					if (metricA !== metricB) {
						return metricB - metricA;
					}

					return (a.dataset.name || "").localeCompare(b.dataset.name || "");
				});

				ordered.forEach((item) => grid.appendChild(item));
			};

			const updateSummary = (visibleCount) => {
				if (!summaryEl) {
					return;
				}

				if (!visibleCount) {
					summaryEl.textContent = "No assets match the current filters.";
					return;
				}

				const parts = [`Showing ${visibleCount} of ${totalCount} assets`];
				if (selectedTag !== "all") {
					const activeTagButton = findTagButton(tagButtons, selectedTag);
					parts.push(`for ${getTagLabel(activeTagButton, defaultTitle)}`);
				}

				const rawQuery = (searchInput?.value || "").trim();
				if (rawQuery) {
					parts.push(`matching "${rawQuery}"`);
				}

				summaryEl.textContent = `${parts.join(" ")}.`;
			};

			const applyState = () => {
				sortItems();

				const rawQuery = (searchInput?.value || "").trim();
				const query = normalize(rawQuery);
				let visibleCount = 0;

				items.forEach((item) => {
					const tags = parseTags(item.dataset.assetTags);
					const matchesTag = selectedTag === "all" || tags.includes(selectedTag);
					const name = normalize(item.dataset.name);
					const description = normalize(item.dataset.description);
					const matchesQuery = !query || name.includes(query) || description.includes(query);
					const visible = matchesTag && matchesQuery;
					item.classList.toggle("asset-hub-hidden", !visible);
					if (visible) {
						visibleCount += 1;
					}
				});

				tagButtons.forEach((button) => {
					const active = normalizeTag(button.dataset.assetTag) === selectedTag;
					button.classList.toggle("active", active);
					button.setAttribute("aria-pressed", active ? "true" : "false");
				});

				sortButtons.forEach((button) => {
					const active = button.dataset.assetSort === sortOrder;
					button.classList.toggle("active", active);
					button.setAttribute("aria-pressed", active ? "true" : "false");
				});

				if (titleEl) {
					if (selectedTag === "all") {
						titleEl.textContent = defaultTitle;
					} else {
						const activeTagButton = findTagButton(tagButtons, selectedTag);
						titleEl.textContent = getTagLabel(activeTagButton, defaultTitle);
					}
				}

				updateSummary(visibleCount);
			};

			tagButtons.forEach((button) => {
				button.addEventListener("click", () => {
					selectedTag = normalizeTag(button.dataset.assetTag) || "all";
					applyState();
					syncUrl();
					trackEvent("asset_portal_tag_filter_select", {
						tag: selectedTag,
						sort_order: sortOrder
					});
				});
			});

			sortButtons.forEach((button) => {
				button.addEventListener("click", () => {
					sortOrder = button.dataset.assetSort === "timestamp" ? "timestamp" : "stars";
					applyState();
					syncUrl();
					trackEvent("asset_portal_sort_select", {
						tag: selectedTag,
						sort_order: sortOrder
					});
				});
			});

			if (searchInput) {
				const onInput = () => {
					applyState();
					syncUrl();
				};
				searchInput.addEventListener("input", onInput);
				searchInput.addEventListener("propertychange", onInput);
			}

			window.addEventListener("popstate", () => {
				readUrlState();
				applyState();
			});

			readUrlState();
			applyState();
		});
	});
})();
