#!/bin/bash
# Costruisce la versione web completa in build/web:
#   il gioco Godot, la pagina per i telefoni (telefono/) e il tavolo Canvas per le TV (tv/).
# Uso: strumenti/costruisci_web.sh [percorso di godot]
set -e
cd "$(dirname "$0")/.."
GODOT="${1:-godot}"
rm -rf build/web
mkdir -p build/web
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Web" build/web/index.html
cp -r web/telefono web/tv web/comune.js build/web/
# Se il browser non ha WebGL 2 (capita su alcuni televisori) si passa al tavolo Canvas 2D.
python3 - <<'PY'
p = "build/web/index.html"
s = open(p, encoding="utf-8").read()
guardia = """<script>
(function () {
  var ok = false;
  try { ok = !!document.createElement('canvas').getContext('webgl2'); } catch (e) { ok = false; }
  if (!ok) { location.replace('tv/' + location.search); }
})();
</script>
"""
if "tv/' + location.search" not in s:
    s = s.replace("<head>", "<head>\n" + guardia, 1)
    s = s.replace("<html", '<html lang="it"', 1) if 'lang=' not in s[:200] else s
open(p, "w", encoding="utf-8").write(s)
PY
touch build/web/.nojekyll
du -sh build/web
