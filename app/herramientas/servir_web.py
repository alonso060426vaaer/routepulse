"""Sirve la versión web compilada (build/web) para probarla en la PC.

A diferencia de `python -m http.server`, le dice al navegador que no guarde copia
(Cache-Control: no-cache): al recompilar con `flutter build web`, una recarga normal
ya muestra la versión nueva.

    python herramientas/servir_web.py            # http://127.0.0.1:8781
    python herramientas/servir_web.py 8790
"""
import functools
import http.server
import pathlib
import sys

WEB = pathlib.Path(__file__).resolve().parent.parent / "build" / "web"


class SinCache(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm", ".mjs": "text/javascript"}

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache, must-revalidate")
        super().end_headers()


def main() -> None:
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8781
    if not (WEB / "index.html").exists():
        sys.exit(f"No existe {WEB}. Primero: flutter build web --dart-define=API_URL=...")
    handler = functools.partial(SinCache, directory=str(WEB))
    with http.server.ThreadingHTTPServer(("127.0.0.1", port), handler) as server:
        print(f"RoutePulse web en http://localhost:{port}  (Ctrl+C para detener)", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()
