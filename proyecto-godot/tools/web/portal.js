/* Aviso de avance al portal (lo llama scripts/portal.gd). El portal muestra el juego en un marco del MISMO sitio:
   el mensaje se dirige solo a ese origen, asi otra pagina que enmarque el juego no recibe nada. */
window.JTPortal = Object.freeze({
	avance: function (json) {
		if (window.parent !== window) window.parent.postMessage(JSON.parse(json), window.location.origin);
	}
});
