#!/usr/bin/env bash
# Local static route audit for docs.muonnoi.org (no deploy).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export ROOT
PORT="${PORT:-4173}"
BASE="${BASE:-http://127.0.0.1:${PORT}}"

need=(
  /
  /system/
  /system/architecture.html
  /system/method.html
  /system/governance.html
  /system/api.html
  /en/
  /en/system/
  /legal/privacy.html
  /legal/terms.html
  /assets/style.css
  /assets/app.js
  /assets/layout.js
  /assets/search.js
  /assets/copy.js
  /partials/sidebar.html
  /robots.txt
  /sitemap.xml
  /404.html
)

ghost=(
  /system/principles.html
  /system/modules.html
  /system/roadmap.html
  /api/endpoints.html
  /fr/
  /ja/
)

resolve_public() {
  local path="$1" file
  [[ "$path" == "/" ]] && { echo "index.html"; return; }
  file="${path#/}"
  [[ "$file" == */ ]] && file="${file}index.html"
  echo "$file"
}

echo "== need (expect 200) @ ${BASE} =="
fail=0
for p in "${need[@]}"; do
  code=$(curl -s -o /dev/null -w '%{http_code}' "${BASE}${p}" || echo ERR)
  if [[ "$code" != "200" ]]; then
    echo "FAIL $code $p"; fail=1
  else
    echo "OK   $code $p"
  fi
done

echo "== ghost (expect 404 locally; live may soft-404 until redeploy) =="
for p in "${ghost[@]}"; do
  code=$(curl -s -o /dev/null -w '%{http_code}' "${BASE}${p}" || echo ERR)
  if [[ "$code" == "404" ]]; then
    echo "OK   $code $p"
  else
    echo "FAIL $code $p (want 404 on static máy)"; fail=1
  fi
done

# sitemap must only list existing files under public/
echo "== sitemap locs vs public =="
while read -r loc; do
  path="${loc#https://docs.muonnoi.org}"
  file="$(resolve_public "$path")"
  if [[ -f "$ROOT/public/$file" ]]; then
    echo "OK   $loc"
  else
    echo "MISS $loc → public/$file"; fail=1
  fi
done < <(rg -o 'https://docs\.muonnoi\.org[^<]+' "$ROOT/public/sitemap.xml")

# hreflang absolute URLs + lang <option value="/..."> must resolve
echo "== hreflang + lang options vs public =="
while read -r loc; do
  [[ -z "$loc" ]] && continue
  path="${loc#https://docs.muonnoi.org}"
  file="$(resolve_public "$path")"
  if [[ -f "$ROOT/public/$file" ]]; then
    echo "OK   $loc"
  else
    echo "MISS $loc → public/$file"; fail=1
  fi
done < <(python3 - <<'PY'
from pathlib import Path
import os, re
pub = Path(os.environ["ROOT"]) / "public"
pat = re.compile(r'hreflang="[^"]+"\s+href="(https://docs\.muonnoi\.org[^"]+)"')
seen = set()
for p in pub.rglob("*.html"):
    text = p.read_text(encoding="utf-8", errors="ignore")
    for m in pat.finditer(text):
        seen.add(m.group(1))
for u in sorted(seen):
    print(u)
PY
)

while read -r path; do
  [[ -z "$path" ]] && continue
  file="$(resolve_public "$path")"
  if [[ -f "$ROOT/public/$file" ]]; then
    echo "OK   option $path"
  else
    echo "MISS option $path → public/$file"; fail=1
  fi
done < <(python3 - <<'PY'
from pathlib import Path
import os, re
pub = Path(os.environ["ROOT"]) / "public"
pat = re.compile(r'option value="(/[^"]*)"')
seen=set()
for p in pub.rglob("*.html"):
    text=p.read_text(encoding="utf-8", errors="ignore")
    for m in pat.finditer(text):
        seen.add(m.group(1))
for u in sorted(seen):
    print(u)
PY
)

exit "$fail"
