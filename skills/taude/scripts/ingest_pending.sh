#!/usr/bin/env bash
# ingest_pending.sh: does `/taude ingest` have anything to do? A cheap check the
# scheduler runs (`only_if:`) so Claude isn't started for an empty ingest.
#
#   ingest_pending.sh [ARCHIVORE_DIR]    # default: the current folder
#
# Prints one line saying why, and exits:
#   0  there is work: a raw file has no `taude-ingested:` stamp, schema.md
#      changed since the last ingest wrote log.md (a proposal approved, so
#      unfiled files may back-fill), or a raw file couldn't be read (iCloud);
#   1  nothing to do;
#   2  not an Archivore folder.
set -u
cd "${1:-.}" 2>/dev/null || { echo "no such folder: ${1:-.}"; exit 2; }
[ -d Raw ] && [ -d Wiki ] || { echo "not an Archivore folder (no Raw/ and Wiki/): $PWD"; exit 2; }

shopt -s nullglob
files=(Raw/[0-9]*.md) # the article convention; skips archivore's Raw/index.md
unread=0 new=0
for f in "${files[@]}"; do
  # Only the frontmatter counts: from the first line to the closing ---.
  if ! head=$(awk 'NR == 1 && $0 != "---" { exit } NR > 1 && /^---/ { exit } { print }' "$f" 2>/dev/null); then
    unread=$((unread + 1))
  elif ! grep -q '^taude-ingested:' <<<"$head"; then
    new=$((new + 1))
  fi
done

if [ "$new" -gt 0 ]; then
  echo "$new new raw file(s) to ingest"
  exit 0
fi
if [ "$unread" -gt 0 ]; then
  echo "$unread raw file(s) couldn't be read (not downloaded?); running to be safe"
  exit 0
fi
if [ ! -f Wiki/log.md ] || [ Wiki/schema.md -nt Wiki/log.md ]; then
  echo "schema.md changed since the last ingest; unfiled files may back-fill"
  exit 0
fi
echo "nothing to ingest: no new raw files, schema.md unchanged"
exit 1
