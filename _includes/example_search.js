// Leave startup to the game. Both navigation fields use the same search UI.
const inputs = [...document.querySelectorAll("[data-pagefind-nav-search-input]")];
const listeners = new AbortController();

async function loadExampleSearch() {
	listeners.abort();
	const stylesheet = document.createElement("link");
	stylesheet.rel = "stylesheet";
	stylesheet.href = "/_pagefind/pagefind-component-ui.css";
	document.head.append(stylesheet);

	try {
		await import("/_pagefind/pagefind-component-ui.js");
		await import("/js/learnnav-pagefind-search.js?v={{ site.time | date: '%s' }}");
	} catch (error) {
		// The native GET form still works without inline results.
		console.warn("Could not load inline search", error);
	}
}

for (const input of inputs) {
	input.addEventListener("focus", loadExampleSearch, { signal: listeners.signal });
	input.addEventListener("input", loadExampleSearch, { signal: listeners.signal });
}
if (inputs.includes(document.activeElement)) loadExampleSearch();
