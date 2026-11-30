#!/usr/bin/env bash
# Local static route audit for docs.muonnoi.org (no deploy).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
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
  echo "$code $p"
done

# sitemap must only list existing files under public/
echo "== sitemap locs vs public =="
while read -r loc; do
  path="${loc#https://docs.muonnoi.org}"
  [[ "$path" == "/" ]] && file="index.html" || file="${path#/}"
  [[ "$file" == */ ]] && file="${file}index.html"
  if [[ -f "$ROOT/public/$file" ]]; then
    echo "OK   $loc"
  else
    echo "MISS $loc → public/$file"; fail=1
  fi
done < <(rg -o 'https://docs\.muonnoi\.org[^<]+' "$ROOT/public/sitemap.xml")

exit "$fail"
