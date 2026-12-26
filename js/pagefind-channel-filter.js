export const channelLabel = (channel) => channel[0].toUpperCase() + channel.slice(1);

let countIndex;
let lastQuery;
let lastCounts;

const getCountIndex = () => {
	if (!countIndex) {
		countIndex = import("/_pagefind/pagefind.js").then(async (pagefind) => {
			const index = pagefind.createInstance({});
			await index.filters();
			return index;
		}).catch((error) => {
			countIndex = null;
			throw error;
		});
	}
	return countIndex;
};

const getApiCounts = (query) => {
	if (query !== lastQuery || !lastCounts) {
		lastQuery = query;
		// Count every channel within the API section, independently of the selected filters.
		const request = getCountIndex()
			.then((index) => index.search(query || null, { filters: { section: "API" } }))
			.then((result) => result.filters["API channel"] || {});
		lastCounts = request;
		request.catch(() => {
			if (lastCounts === request) lastCounts = null;
		});
	}
	return lastCounts;
};

export const createChannelFilter = (element, onChange) => {
	// Only the English index includes the API. Preserve the selected channel
	// across language switches without displaying empty counts in other indexes.
	const hasApi = document.documentElement.lang === "en";
	if (!hasApi) element.hidden = true;
	const inputs = [...element.querySelectorAll('input[name="channel"]')];
	const getValue = () => inputs.find((input) => input.checked).value;
	const setValue = (value) => {
		const channel = inputs.some((input) => input.value === value) ? value : "stable";
		inputs.forEach((input) => { input.checked = input.value === channel; });
	};

	// On search pages the navigation forms share the full search's channel,
	// even when their channel controls are hidden for a translated index.
	const pageChannel = document.getElementById("search-channel");
	if (pageChannel) {
		setValue(new URLSearchParams(window.location.search).get("channel"));
		if (element !== pageChannel) {
			pageChannel.addEventListener("change", (event) => {
				if (event.target.checked) setValue(event.target.value);
			});
		}
	}

	element.addEventListener("change", (event) => {
		if (inputs.includes(event.target) && event.target.checked) onChange(getValue());
	});

	let currentQuery;
	let requestId = 0;
	let timer;
	const renderCounts = (counts, placeholder = "—") => {
		inputs.forEach((input) => {
			const count = counts ? counts[channelLabel(input.value)] || 0 : placeholder;
			input.parentElement.querySelector("[data-pagefind-channel-count]").textContent = `(${count})`;
		});
	};

	const updateCounts = (term) => {
		if (!hasApi) return;
		const query = term.trim();
		if (query === currentQuery) return;
		currentQuery = query;
		const id = ++requestId;
		window.clearTimeout(timer);
		renderCounts(null, "…");
		element.setAttribute("aria-busy", "true");
		timer = window.setTimeout(async () => {
			try {
				const counts = await getApiCounts(query);
				if (id === requestId) renderCounts(counts);
			} catch (error) {
				if (id === requestId) {
					renderCounts(null);
					currentQuery = undefined;
				}
				console.warn("Could not load API channel counts", error);
			} finally {
				if (id === requestId) element.removeAttribute("aria-busy");
			}
		}, 180);
	};

	return { getValue, updateCounts, hasApi };
};
