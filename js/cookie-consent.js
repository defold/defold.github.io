(function() {
	'use strict';

	const measurementId = 'G-09BQGLZ20Q';
	const disableKey = 'ga-disable-' + measurementId;
	let analyticsLoaded = false;
	let analyticsEnabled = false;

	function enableAnalytics(remaining) {
		if (analyticsEnabled) return;
		analyticsEnabled = true;
		const cookieExpires = Math.floor(remaining / 1000);
		if (analyticsLoaded) {
			window[disableKey] = false;
			window.gtag('set', 'cookie_expires', cookieExpires);
			window.gtag('consent', 'update', { analytics_storage: 'granted' });
			return;
		}
		analyticsLoaded = true;

		// Leave both globals absent until opt-in. Existing event helpers will
		// skip earlier interactions instead of queuing them for later.
		window.dataLayer = [];
		window.gtag = function() {
			if (arguments[0] === 'event') {
				// Keep gtag defined so event helpers don't fall back to dataLayer.
				if (!analyticsEnabled) return;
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
			cookie_expires: cookieExpires
		});

		// Load the container once. A second Google tag would duplicate page views.
		window.dataLayer.push({ 'gtm.start': Date.now(), event: 'gtm.js' });
		const script = document.createElement('script');
		script.async = true;
		script.src = 'https://www.googletagmanager.com/gtm.js?id=GTM-TK7DKT73';
		document.head.appendChild(script);
	}

	function disableAnalytics() {
		if (!analyticsEnabled) return;
		// Stop automatic measurement too, without reloading open forms.
		analyticsEnabled = false;
		window[disableKey] = true;
		window.gtag('consent', 'update', { analytics_storage: 'denied' });
	}

	// Only the automatic prompt and tracking depend on this optional script.
	// Browsers that block cookie notices can still offer manual settings.
	window.addEventListener('defoldanalyticschange', function(event) {
		const { choice, remaining } = event.detail;
		if (choice === 'accepted') {
			enableAnalytics(remaining);
		} else {
			disableAnalytics();
			if (!choice) document.getElementById('cookie-consent').hidden = false;
		}
	});
})();
