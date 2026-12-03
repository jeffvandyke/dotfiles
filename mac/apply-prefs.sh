#!/usr/bin/env bash
# apply-prefs: import Easy Move+Resize and Rectangle preferences from this repo.
# Quit both apps first (a running app caches its preferences and can overwrite the import).
#
# Quirk: Easy Move+Resize does NOT use its bundle ID as the defaults domain; it stores everything in
# a generic suite called "userPrefs" (ModifierFlags, ResizeOnly, ...). Importing replaces that whole domain,
# which on this setup holds only Easy Move+Resize's keys.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for domain in userPrefs com.knollsoft.Rectangle; do
  file="$REPO/prefs/$domain.plist"
  [[ -f "$file" ]] || { echo "missing $file" >&2; exit 1; }
  defaults import "$domain" "$file"
  echo "imported $domain"
done
echo "done. Relaunch Easy Move+Resize and Rectangle."
