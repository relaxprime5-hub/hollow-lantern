#!/usr/bin/env python3
"""build/web -> build/site: wasm'ı sıkıştırır (32 MB dosya sınırı) ve yükleyiciyi ekler."""
import gzip, os, shutil, re
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
src, dst = os.path.join(root, "build/web"), os.path.join(root, "build/site")
os.makedirs(dst, exist_ok=True)
for f in ["index.js", "index.pck", "index.audio.worklet.js", "index.audio.position.worklet.js"]:
    shutil.copy(os.path.join(src, f), dst)
with open(os.path.join(src, "index.wasm"), "rb") as a, open(os.path.join(dst, "engine.bin"), "wb") as b:
    b.write(gzip.compress(a.read(), 9, mtime=0))
h = open(os.path.join(src, "index.html")).read()
loader = """<script>
// Motor dosyası sıkıştırılmış gelir; burada açılır.
const _fetch = window.fetch.bind(window);
window.fetch = async (u, o) => {
  if (!String(u.url || u).endsWith('index.wasm')) return _fetch(u, o);
  const r = await _fetch('engine.bin');
  if (!r.ok) return r;
  return new Response(r.body.pipeThrough(new DecompressionStream('gzip')), { headers: { 'Content-Type': 'application/wasm' } });
};
</script>
<div id="rotate">Telefonu yan çevir</div>
<style>#rotate{display:none;position:fixed;left:0;right:0;top:18%;text-align:center;color:#ffd35a;font:16px monospace;z-index:9;pointer-events:none}
@media (orientation:portrait) and (pointer:coarse){#rotate{display:block}}</style>
"""
h = h.replace('<script src="index.js">', loader + '<script src="index.js">')
h = re.sub(r'<title>.*?</title>', '<title>Hollow Lantern</title>\n<meta name="claude:search" content="Hollow Lantern demo, a pixel art fantasy RPG with turn-based battles, bullet dodging and a spare-or-strike choice, similar in style to Undertale. Walk a night village, talk to people and face a ghostly bell ringer. Playable with keyboard or touch.">', h)
h = re.sub(r'<link[^>]*(icon|apple-touch)[^>]*>\n?', '', h)
h = h.replace('<img id="status-splash"', '<img hidden id="status-splash"').replace('src="index.png"', 'src="data:,"')
open(os.path.join(dst, "index.html"), "w").write(h)
for f in sorted(os.listdir(dst)):
    print(f, os.path.getsize(os.path.join(dst, f)))
