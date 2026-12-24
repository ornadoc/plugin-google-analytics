#!/usr/bin/env bash
# Prints the Google Analytics tag for the <head> of every website page: orna
# runs it once per website build or preview, with ORNA_ROOT (the site's folder),
# ORNA_CONFIG (its .ornarc) and the plugin's settings in ORNA_OPT_<KEY>.
# GA_* environment variables win, such as for a deploy build:
#   plugins:
#     google-analytics:
#       id: G-XXXXXXXXXX          ($GA_ID)
#       consent: on|off           ($GA_CONSENT, default off)
#       consent-text: text, or a .orna/.md file of the site ($GA_CONSENT_TEXT)
set -euo pipefail

site="${ORNA_ROOT:?run by orna for a website page}"
orna="${ORNA:-orna}"
fail() { echo "google-analytics: $*" >&2; exit 1; }

id="${GA_ID:-${ORNA_OPT_ID:-}}"
consent="${GA_CONSENT:-${ORNA_OPT_CONSENT:-}}"
text="${GA_CONSENT_TEXT:-${ORNA_OPT_CONSENT_TEXT:-}}"
text="${text:-This site uses cookies from Google Analytics to count visits.}"

[[ -n "$id" ]] || exit 0 # no ID: pages stay as they are
# The ID goes into the page's HTML and script, so only the G-XXXXXXXXXX form is allowed.
[[ "$id" =~ ^G-[A-Z0-9]+$ ]] || fail "\"$id\" is not a measurement ID like G-XXXXXXXXXX"
case "${consent:-off}" in
  on | true | yes) consent=on ;;
  off | false | no) consent=off ;;
  *) fail "consent is \"$consent\", use on or off" ;;
esac

if [[ "$consent" == off ]]; then
  printf '%s' "<script async src=\"https://www.googletagmanager.com/gtag/js?id=$id\"></script><script>window.dataLayer=window.dataLayer||[];function gtag(){dataLayer.push(arguments);}gtag('js',new Date());gtag('config','$id');</script>"
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# consent_html prints the banner text as HTML: a .orna/.md file is rendered by
# orna, anything else is plain text. The file's path is from the .ornarc's folder
# ("/x" from the site's), and it must be in the site.
consent_html() {
  if [[ "$text" != *.orna && "$text" != *.md ]]; then
    local t="${text//&/&amp;}"
    t="${t//</&lt;}"
    printf '%s' "${t//>/&gt;}"
    return
  fi
  local rc="${ORNA_CONFIG:-$site/.ornarc}" file root
  if [[ "$text" == /* ]]; then file="$site$text"; else file="$(dirname "$rc")/$text"; fi
  [[ -f "$file" ]] || fail "consent-text: $text is not a file ($file)"
  file=$(realpath "$file")
  root=$(realpath "$site")
  [[ "$file" == "$root"/* ]] || fail "consent-text: $text must be in the site folder"
  # A single document: orna runs head commands for website pages only, so this does not loop.
  "$orna" build "$file" -root "$site" -o "$tmp/consent.html" >"$tmp/consent.log" 2>&1 || fail "could not render $text: $(cat "$tmp/consent.log")"
  local dir="${file#"$root"/}"
  [[ "$dir" == */* ]] && dir="/${dir%/*}/" || dir="/"
  # The page's content (inside <main>), with links relative to the file made
  # site-root links ("/legal/privacy.orna"); orna writes those as each page's own links.
  awk 'BEGIN { RS = "^$" } {
         # the page main, whatever its other attributes (id="page-...")
         if (!match($0, /<main[^>]*class="orna-page[^"]*"[^>]*>/)) exit 1
         body = substr($0, RSTART + RLENGTH); e = 0
         for (i = index(body, "</main>"); i; i = index(substr(body, e + 1), "</main>")) e += i
         printf "%s", substr(body, 1, e - 1) }' "$tmp/consent.html" |
    awk -v dir="$dir" '
      function resolve(link,   q, p, n, parts, out, i, m) {
        if (link == "" || link ~ /^([a-zA-Z][a-zA-Z0-9+.-]*:|#|\/)/) return link
        q = ""; p = link
        if (match(link, /[?#]/)) { q = substr(link, RSTART); p = substr(link, 1, RSTART - 1) }
        n = split(dir p, parts, "/"); m = 0
        for (i = 1; i <= n; i++) {
          if (parts[i] == "." || (parts[i] == "" && i < n)) continue
          if (parts[i] == "..") { if (m) m--; continue }
          out[++m] = parts[i]
        }
        p = ""
        for (i = 1; i <= m; i++) p = p "/" out[i]
        return (p == "" ? "/" : p) q
      }
      BEGIN { RS = "^$" }
      { s = $0; r = ""
        while (match(s, /(href|src)="[^"]*"/)) {
          st = RSTART; ln = RLENGTH; a = substr(s, st, ln); eq = index(a, "\"")
          r = r substr(s, 1, st - 1) substr(a, 1, eq) resolve(substr(a, eq + 1, ln - eq - 1)) "\""
          s = substr(s, st + ln)
        }
        printf "%s", r s }' ||
    fail "could not find the page content of $text as built by orna. The plugin may be older than orna: update it with \`orna plugin update\`"
}

# The banner waits in a <template> until the page has loaded; the tag loads only
# after the visitor accepts, and the choice is kept in localStorage.
printf '%s' '<style>.ga-consent{position:fixed;left:16px;right:16px;bottom:16px;z-index:1000;max-width:720px;margin:0 auto;padding:16px 20px;display:flex;flex-wrap:wrap;gap:12px 20px;align-items:center;background:var(--surface-2,#f1f5f9);color:var(--text,inherit);border:1px solid var(--border,#e2e8f0);border-radius:10px;box-shadow:0 8px 24px rgba(0,0,0,.15)}.ga-consent-text{flex:1 1 280px}.ga-consent-text>:first-child{margin-top:0}.ga-consent-text>:last-child{margin-bottom:0}.ga-consent button{font:inherit;padding:6px 16px;border-radius:6px;cursor:pointer;border:1px solid var(--border,#e2e8f0);background:transparent;color:inherit}.ga-consent button[data-ga=granted]{background:var(--accent,#4f46e5);border-color:var(--accent,#4f46e5);color:#fff}@media print{.ga-consent{display:none}}</style>'
printf '%s' '<template id="ga-consent"><div class="ga-consent" role="dialog" aria-label="Cookie consent"><div class="ga-consent-text">'
consent_html
printf '%s' '</div><div><button type="button" data-ga="denied">Decline</button> <button type="button" data-ga="granted">Accept</button></div></div></template>'
printf '%s' "<script>(function(){var id='$id',k='ga-consent',c=null;function load(){var s=document.createElement('script');s.async=true;s.src='https://www.googletagmanager.com/gtag/js?id='+id;document.head.appendChild(s);window.dataLayer=window.dataLayer||[];window.gtag=function(){dataLayer.push(arguments);};gtag('js',new Date());gtag('config',id);}try{c=localStorage.getItem(k);}catch(e){}if(c==='granted'){load();return;}if(c==='denied')return;document.addEventListener('DOMContentLoaded',function(){var b=document.getElementById(k).content.firstElementChild.cloneNode(true);document.body.appendChild(b);b.addEventListener('click',function(e){var v=e.target.getAttribute('data-ga');if(!v)return;try{localStorage.setItem(k,v);}catch(x){}b.remove();if(v==='granted')load();});});})();</script>"
