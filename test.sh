#!/usr/bin/env bash
# Self-test: builds a small site with the google-analytics plugin and checks the pages.
#   ORNA=/path/to/orna (default: orna on PATH)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
orna="${ORNA:-orna}"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export ORNA_PLUGINS="$tmp/plugins"
unset GA_ID GA_CONSENT GA_CONSENT_TEXT ORNA_CONFIG
"$orna" plugin add "$here" >/dev/null

site="$tmp/site"
mkdir -p "$site/docs" "$site/legal"
printf '# Home\n' >"$site/index.orna"
printf '# Guide\n' >"$site/docs/guide.orna"
printf '# Privacy\n' >"$site/legal/privacy.orna"

fail=0
expect() { grep -qF -- "$2" "$1" || { echo "FAIL $1: missing $2" >&2; fail=1; }; }
reject() { ! grep -qF -- "$2" "$1" || { echo "FAIL $1: has $2" >&2; fail=1; }; }
build() { "$orna" build "$site" -o "$tmp/$1" 2>"$tmp/$1.log" || { echo "build $1 failed: $(cat "$tmp/$1.log")" >&2; return 1; }; }

# The tag, in the <head> of every page.
printf 'website:\n  name: Acme\nplugins:\n  google-analytics:\n    id: "G-ABC123"\n' >"$site/.ornarc"
build d1
for p in index.html docs/guide.html legal/privacy.html; do
  expect "$tmp/d1/$p" "<script async src=\"https://www.googletagmanager.com/gtag/js?id=G-ABC123\"></script>"
  expect "$tmp/d1/$p" "gtag('config','G-ABC123');</script></head>"
done

# GA_ID wins over .ornarc.
GA_ID=G-ENV9 build d2
expect "$tmp/d2/index.html" 'id=G-ENV9'

# A bad ID stops the build.
if GA_ID='G-1"><script>' "$orna" build "$site" -o "$tmp/d3" 2>"$tmp/d3.log"; then echo "FAIL bad ID built" >&2; fail=1; fi
expect "$tmp/d3.log" 'is not a measurement ID'

# Consent on, with plain text (the list form of plugins:): escaped, and no tag until Accept.
printf 'plugins:\n  - google-analytics:\n      id: G-ABC123\n      consent: on\n      consent-text: "Cookies <ok> & more"\n' >"$site/.ornarc"
build d4
expect "$tmp/d4/index.html" '<div class="ga-consent-text">Cookies &lt;ok&gt; &amp; more</div>'
expect "$tmp/d4/index.html" '})();</script></head>'
reject "$tmp/d4/index.html" '<script async src='

# Consent text from an .orna file, found from the .ornarc's folder; its links, relative
# to the file or from the site root, written by orna as each page's own links.
printf 'We use **cookies**. [Privacy](privacy.orna#top) [Home](/index.orna) [Guide](../docs/guide.md) [Site](https://x.test/a.orna)\n' >"$site/legal/_consent.orna"
printf 'plugins:\n  google-analytics:\n    id: G-ABC123\n    consent: on\n    consent-text: legal/_consent.orna\n' >"$site/.ornarc"
build d5
expect "$tmp/d5/index.html" '<p>We use <strong>cookies</strong>. <a href="./legal/privacy.html#top">Privacy</a> <a href="./index.html">Home</a> <a href="./docs/guide.html">Guide</a> <a href="https://x.test/a.orna">Site</a></p>'
expect "$tmp/d5/docs/guide.html" '<a href="../legal/privacy.html#top">Privacy</a> <a href="../index.html">Home</a> <a href="../docs/guide.html">Guide</a>'
# With clean-urls, links are folders, and pages are one folder deeper.
printf 'website:\n  clean-urls: true\n' >>"$site/.ornarc"
build d6
expect "$tmp/d6/docs/guide/index.html" '<a href="../../legal/privacy/#top">Privacy</a> <a href="../../">Home</a>'

# A missing file, a file outside the site or a bad consent value stops the build.
for bad in 'GA_CONSENT_TEXT=nope.orna|is not a file' 'GA_CONSENT_TEXT=../outside.orna|must be in the site folder' 'GA_CONSENT=maybe|use on or off'; do
  printf 'x\n' >"$tmp/outside.orna"
  if env "${bad%%|*}" "$orna" build "$site" -o "$tmp/d7" 2>"$tmp/d7.log"; then echo "FAIL ${bad%%|*} built" >&2; fail=1; fi
  expect "$tmp/d7.log" "${bad#*|}"
done

# A page layout this version does not know stops with a message, not silently.
printf '#!/usr/bin/env bash\necho "<body>new layout</body>" >"${@: -1}"\n' >"$tmp/fake-orna"
chmod +x "$tmp/fake-orna"
if ORNA="$tmp/fake-orna" ORNA_ROOT="$site" GA_ID=G-ABC123 GA_CONSENT=on GA_CONSENT_TEXT=/legal/_consent.orna \
  bash "$here/ga.sh" >/dev/null 2>"$tmp/layout.log"; then echo "FAIL unknown layout built" >&2; fail=1; fi
expect "$tmp/layout.log" 'orna plugin update'

# No ID: pages stay as they are. Single documents never get the tag.
rm "$site/.ornarc"
build d8
reject "$tmp/d8/index.html" 'gtag'
printf 'plugins:\n  google-analytics:\n    id: G-ABC123\n' >"$site/.ornarc"
"$orna" build "$site/index.orna" -o "$tmp/single.html" >/dev/null 2>&1
reject "$tmp/single.html" 'gtag'

((fail == 0)) && echo "ok google-analytics"
exit "$fail"
