#!/usr/bin/env python3
"""Editor de Sprites de Crónicas de Albor.
Servidor local (solo Python estándar, sin instalar nada). Abre una página en tu navegador
donde cambias los sprites del juego arrastrando imágenes. Guarda directamente en assets/ y
conserva copias de seguridad en tools/sprite_studio/backups/.
"""
import http.server, json, os, shutil, struct, sys, threading, time, urllib.parse, webbrowser

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.abspath(os.path.join(HERE, "..", ".."))
if len(sys.argv) > 1 and os.path.isdir(sys.argv[1]):
    PROJECT = os.path.abspath(sys.argv[1])
ASSETS = os.path.join(PROJECT, "assets")
BACKUPS = os.path.join(HERE, "backups")
PORT = 8765
MAX_HISTORY = 20

CATEGORIES = [  # (carpeta relativa, nombre visible, ¿es hoja 4x3?)
    ("assets/sprites", "Personajes y enemigos", True),
    ("assets/sprites/items", "Objetos (inventario)", False),
    ("assets/props", "Decoración del mundo", False),
    ("assets/fx", "Efectos", False),
    ("assets/ui", "Interfaz", False),
    ("assets/world", "Terreno", False),
]
NAMES = {  # nombres amigables (opcional)
    "hero": "Héroe", "goblin": "Goblin", "wraith": "Espectro", "guardian": "Guardián (jefe)",
    "villager": "Aldeano / NPC",
}

def png_size(path):
    try:
        with open(path, "rb") as f:
            h = f.read(24)
        if h[:8] != b"\x89PNG\r\n\x1a\n":
            return None
        return struct.unpack(">II", h[16:24])
    except OSError:
        return None

def safe_rel(rel):
    """Devuelve la ruta absoluta si rel es un PNG dentro de assets/, si no None."""
    rel = rel.replace("\\", "/").lstrip("/")
    if not rel.startswith("assets/") or not rel.lower().endswith(".png") or ".." in rel.split("/"):
        return None
    full = os.path.abspath(os.path.join(PROJECT, rel))
    if not full.startswith(ASSETS + os.sep):
        return None
    return full

def hist_dir(rel):
    return os.path.join(BACKUPS, rel.replace("/", "__"))

def list_assets():
    out = []
    for folder, label, sheet in CATEGORIES:
        d = os.path.join(PROJECT, folder)
        if not os.path.isdir(d):
            continue
        for fn in sorted(os.listdir(d)):
            if not fn.lower().endswith(".png"):
                continue
            full = os.path.join(d, fn)
            if not os.path.isfile(full):
                continue
            sz = png_size(full)
            if not sz:
                continue
            rel = folder + "/" + fn
            stem = fn[:-4]
            hd = hist_dir(rel)
            out.append({
                "path": rel, "file": fn, "name": NAMES.get(stem, stem.replace("_", " ")),
                "category": label, "sheet": bool(sheet and sz[0] % 4 == 0 and sz[1] % 3 == 0),
                "w": sz[0], "h": sz[1], "v": int(os.path.getmtime(full)),
                "edited": os.path.isdir(hd) and len(os.listdir(hd)) > 0,
            })
    return out

def backup(rel, full):
    hd = hist_dir(rel)
    os.makedirs(hd, exist_ok=True)
    if not os.path.exists(os.path.join(hd, "000_original.png")) and os.path.exists(full):
        shutil.copy2(full, os.path.join(hd, "000_original.png"))
    elif os.path.exists(full):
        shutil.copy2(full, os.path.join(hd, time.strftime("%Y%m%d_%H%M%S") + ".png"))
    files = sorted(f for f in os.listdir(hd) if f != "000_original.png")
    for old in files[:-MAX_HISTORY]:
        os.remove(os.path.join(hd, old))

class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _send(self, code, body=b"", ctype="application/json"):
        if isinstance(body, (dict, list)):
            body = json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        u = urllib.parse.urlparse(self.path)
        q = urllib.parse.parse_qs(u.query)
        p = urllib.parse.unquote(u.path)
        if p in ("/", "/index.html"):
            with open(os.path.join(HERE, "index.html"), "rb") as f:
                return self._send(200, f.read(), "text/html; charset=utf-8")
        if p == "/api/list":
            return self._send(200, {"project": PROJECT, "items": list_assets()})
        if p.startswith("/file/"):
            full = safe_rel(p[6:])
            if full and os.path.isfile(full):
                with open(full, "rb") as f:
                    return self._send(200, f.read(), "image/png")
            return self._send(404)
        if p == "/api/history":
            rel = q.get("path", [""])[0]
            if not safe_rel(rel):
                return self._send(400)
            hd = hist_dir(rel)
            items = []
            if os.path.isdir(hd):
                for fn in sorted(os.listdir(hd), reverse=True):
                    if fn == "000_original.png":
                        continue
                    items.append({"id": fn[:-4], "label": fn[:-4].replace("_", " ")})
                if os.path.exists(os.path.join(hd, "000_original.png")):
                    items.append({"id": "000_original", "label": "Original (la primera versión)"})
            return self._send(200, items)
        if p.startswith("/history/"):
            rel, _, bid = p[9:].rpartition("/")
            if not safe_rel(rel) or not bid.replace("_", "").isalnum():
                return self._send(400)
            f = os.path.join(hist_dir(rel), bid + ".png")
            if os.path.isfile(f):
                with open(f, "rb") as fh:
                    return self._send(200, fh.read(), "image/png")
            return self._send(404)
        self._send(404)

    def do_POST(self):
        u = urllib.parse.urlparse(self.path)
        q = urllib.parse.parse_qs(u.query)
        rel = q.get("path", [""])[0]
        full = safe_rel(rel)
        if not full:
            return self._send(400, {"error": "Ruta no válida"})
        if u.path == "/api/save":
            n = int(self.headers.get("Content-Length", "0"))
            data = self.rfile.read(n)
            if data[:8] != b"\x89PNG\r\n\x1a\n":
                return self._send(400, {"error": "No es un PNG"})
            if n > 40 * 1024 * 1024:
                return self._send(400, {"error": "Archivo demasiado grande"})
            backup(rel, full)
            with open(full, "wb") as f:
                f.write(data)
            return self._send(200, {"ok": True})
        if u.path == "/api/restore":
            bid = q.get("id", [""])[0]
            src = os.path.join(hist_dir(rel), bid + ".png")
            if not bid.replace("_", "").isalnum() or not os.path.isfile(src):
                return self._send(404, {"error": "Copia no encontrada"})
            with open(src, "rb") as f:
                data = f.read()
            backup(rel, full)
            with open(full, "wb") as f:
                f.write(data)
            return self._send(200, {"ok": True})
        self._send(404)

def main():
    if not os.path.isdir(ASSETS):
        print("No encuentro la carpeta assets/ en:", PROJECT)
        print("Pon esta carpeta (sprite_studio) dentro de tools/ del proyecto, o ejecuta:")
        print("  python server.py RUTA_DEL_PROYECTO")
        sys.exit(1)
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    url = "http://127.0.0.1:%d/" % PORT
    print("Editor de Sprites listo en", url)
    print("Proyecto:", PROJECT)
    print("(Cierra esta ventana para terminar)")
    threading.Timer(0.8, lambda: webbrowser.open(url)).start()
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass

if __name__ == "__main__":
    main()
