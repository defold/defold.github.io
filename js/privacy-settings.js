(function() {
	'use strict';

	const banner = document.getElementById('cookie-consent');
	const statuses = banner.querySelectorAll('[data-cookie-status]');
	const storageKey = 'defold-analytics-consent-v1';
	const lifetime = 180 * 24 * 60 * 60 * 1000;
	let settingsButton;
	let expiryTimer;

	// Reserve space for keyboard focus and the language suggestion while
	// the banner is open. Its height varies with the language and viewport.
	if (window.ResizeObserver) {
		const suggestion = document.querySelector('.language-suggestion');
		new ResizeObserver(function() {
			const height = banner.offsetHeight + 'px';
			document.documentElement.style.setProperty('--cookie-banner-height', height);
			if (suggestion) suggestion.style.setProperty('--cookie-banner-height', height);
		}).observe(banner);
	}

	function readChoice() {
		try {
			const saved = JSON.parse(localStorage.getItem(storageKey));
			if (saved && (saved.choice === 'accepted' || saved.choice === 'rejected') &&
				Number.isSafeInteger(saved.time) && saved.time <= Date.now() && saved.time + lifetime > Date.now()) {
				return saved;
			}
			if (saved) {
				localStorage.removeItem(storageKey);
			}
		} catch (error) {
			// Blocked storage or invalid data never grants consent.
		}
		return null;
	}

	function clearAnalyticsCookies() {
		try {
			for (const cookie of document.cookie.split(';')) {
				const name = cookie.trim().split('=')[0];
				// Include the old site session cookie. The forum still uses the shared _ga.
				if (name !== 'defold_ga' && name !== 'defold_ga_09BQGLZ20Q' && name !== '_ga_09BQGLZ20Q') continue;

				const expired = name + '=; Max-Age=0; Path=/';
				document.cookie = expired;
				document.cookie = expired + '; Domain=' + location.hostname;
				if (location.hostname.endsWith('.defold.com')) {
					document.cookie = expired + '; Domain=defold.com';
				}
			}
		} catch (error) {
			// Cookies may be inaccessible in this browser.
		}
	}

	function applyChoice(saved) {
		clearTimeout(expiryTimer);
		const choice = saved && saved.choice;
		const expiresAt = saved ? saved.time + lifetime : 0;
		banner.hidden = true;
		for (const status of statuses) status.hidden = status.dataset.cookieStatus !== choice;
		if (saved) {
			// Recheck long-lived tabs within the browser's maximum timer delay.
			expiryTimer = setTimeout(syncChoice, Math.min(expiresAt - Date.now(), 2147483647));
		}
		if (choice !== 'accepted') clearAnalyticsCookies();

		// The visitor can always manage their choice, even without the optional
		// prompt script. Saving a preference here never loads third-party code.
		window.dispatchEvent(new CustomEvent('defoldanalyticschange', {
			detail: { choice, expiresAt }
		}));
	}

	function syncChoice() {
		applyChoice(readChoice());
	}

	function closeBanner() {
		banner.hidden = true;
		if (settingsButton) {
			settingsButton.focus({ preventScroll: true });
			settingsButton = null;
		}
	}

	document.querySelectorAll('[data-cookie-settings]').forEach(function(button) {
		button.hidden = false;
		button.setAttribute('aria-controls', banner.id);
		button.addEventListener('click', function() {
			settingsButton = button;
			banner.hidden = false;
			banner.focus({ preventScroll: true });
		});
	});

	banner.querySelectorAll('[data-cookie-choice]').forEach(function(button) {
		button.addEventListener('click', function() {
			const saved = { choice: button.dataset.cookieChoice, time: Date.now() };
			try {
				localStorage.setItem(storageKey, JSON.stringify(saved));
			} catch (error) {
				// Honor the choice for this page only if storage is unavailable.
				try { localStorage.removeItem(storageKey); } catch (error) {}
			}
			closeBanner();
			applyChoice(saved);
		});
	});

	banner.querySelector('.cookie-close').addEventListener('click', closeBanner);
	banner.addEventListener('keydown', function(event) {
		if (event.key === 'Escape') closeBanner();
	});
	window.addEventListener('storage', function(event) {
		if (event.key === storageKey || event.key === null) syncChoice();
	});
	window.addEventListener('pageshow', function(event) {
		if (event.persisted) syncChoice();
	});
	syncChoice();
})();
