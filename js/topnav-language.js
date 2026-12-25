(() => {
	const menu = document.querySelector(".topnav-language");

	function closeIfOutside(event) {
		if (menu.open && !menu.contains(event.target)) {
			menu.open = false;
		}
	}

	document.addEventListener("focusin", closeIfOutside);
	document.addEventListener("click", closeIfOutside);
	document.addEventListener("keydown", (event) => {
		if (menu.open && event.key === "Escape") {
			menu.open = false;
			menu.querySelector("summary").focus();
		}
	});
})();
