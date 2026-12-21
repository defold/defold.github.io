document.querySelectorAll('.external-embed').forEach(function(placeholder) {
	const link = placeholder.querySelector('a');
	link.addEventListener('click', function(event) {
		if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
		event.preventDefault();
		const frame = placeholder.querySelector('template').content.querySelector('iframe');
		if (!frame.title) frame.title = link.textContent;
		placeholder.replaceWith(frame);
		frame.focus({ preventScroll: true });
	});
});
