(function() {
	'use strict';

	const measurementId = 'G-09BQGLZ20Q';
	const disableKey = 'ga-disable-' + measurementId;
	const containerUrl = 'https://www.googletagmanager.com/gtm.js?id=GTM-TK7DKT73';
	let consentUntil = 0;
	let preloading = false;
	let containerStarted = false;

	function cookieFlags() {
		return 'Expires=' + new Date(consentUntil).toUTCString();
	}

	function enableAnalytics(expiresAt) {
		if (consentUntil === expiresAt) return;
		const renewing = consentUntil > 0;
		consentUntil = expiresAt;
		if (containerStarted || renewing) {
			window.gtag('set', 'cookie_flags', cookieFlags());
			if (!renewing) {
				window[disableKey] = false;
				window.gtag('consent', 'update', { analytics_storage: 'granted' });
			}
			return;
		}

		// Only queue interactions after opt-in, including those during the download.
		window.dataLayer = [];
		window.gtag = function() {
			if (arguments[0] === 'event') {
				// Keep gtag defined so event helpers don't fall back to dataLayer.
				if (consentUntil <= Date.now()) return;
				// GTM configures the property, but direct events need a destination.
				arguments[2] = Object.assign({ send_to: measurementId }, arguments[2]);
			}
			window.dataLayer.push(arguments);
		};
		window.gtag('consent', 'default', {
			analytics_storage: 'granted',
			ad_storage: 'denied',
			ad_user_data: 'denied',
			ad_personalization: 'denied'
		});
		window.gtag('set', {
			allow_google_signals: false,
			allow_ad_personalization_signals: false,
			// Keep the site's cookies separate from the forum's shared _ga.
			cookie_prefix: 'defold',
			// GA resets relative lifetimes on later hits. Supply only a fixed deadline.
			cookie_expires: 0,
			cookie_flags: cookieFlags()
		});

		window.dataLayer.push({ 'gtm.start': Date.now(), event: 'gtm.js' });
		if (!preloading) preloadContainer();
	}

	function preloadContainer() {
		// GTM loads Analytics during initialization, before script.onload. Fetch the
		// container without executing it so we can recheck consent on arrival.
		preloading = true;
		const preload = document.createElement('link');
		preload.rel = 'preload';
		preload.as = 'script';
		preload.href = containerUrl;
		preload.onload = function() {
			preloading = false;
			if (consentUntil <= Date.now()) return disableAnalytics();
			containerStarted = true;
			const script = document.createElement('script');
			script.async = true;
			script.src = containerUrl;
			document.head.appendChild(script);
		};
		preload.onerror = function() {
			preloading = false;
			disableAnalytics();
		};
		document.head.appendChild(preload);
	}

	function disableAnalytics() {
		if (!consentUntil) return;
		consentUntil = 0;
		if (!containerStarted) {
			// Discard the unsent queue, even if the visitor accepts again later.
			delete window.gtag;
			delete window.dataLayer;
			return;
		}
		// Stop automatic measurement too, without reloading open forms.
		window[disableKey] = true;
		window.gtag('consent', 'update', { analytics_storage: 'denied' });
	}

	// Only the automatic prompt and tracking depend on this optional script.
	// Browsers that block cookie notices can still offer manual settings.
	window.addEventListener('defoldanalyticschange', function(event) {
		const { choice, expiresAt } = event.detail;
		if (choice === 'accepted' && expiresAt > Date.now()) {
			enableAnalytics(expiresAt);
		} else {
			disableAnalytics();
			if (!choice) document.getElementById('cookie-consent').hidden = false;
		}
	});
})();
