#!/usr/bin/env bash
# supergoal-hermes installer — copies the supergoal skill into a Hermes skills directory.
# Idempotent. Safe to re-run.
#
#   ./install.sh            # install to ~/.hermes/skills/devops/supergoal
#   ./install.sh --dry-run  # print what would happen, write nothing
#   HERMES_HOME=/path ./install.sh   # target a non-default profile
set -euo pipefail

DRY=0
[[ "${1:-}" == "--dry-run" ]] && DRY=1

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/skills/supergoal"
HERMES_HOME="${HERMES_HOME:-$HOME/.hermes}"
DEST="$HERMES_HOME/skills/devops/supergoal"

if [[ ! -d "$HERMES_HOME" ]]; then
  echo "error: Hermes home not found at $HERMES_HOME (set HERMES_HOME=...)" >&2
  exit 1
fi
if [[ ! -f "$SRC/SKILL.md" ]]; then
  echo "error: source skill not found at $SRC" >&2
  exit 1
fi

echo "supergoal-hermes installer"
echo "  source: $SRC"
echo "  dest:   $DEST"
[[ $DRY -eq 1 ]] && echo "  mode:   DRY RUN (no writes)"
echo

if [[ $DRY -eq 1 ]]; then
  echo "  would copy SKILL.md + scripts/ + templates/ + references/ -> $DEST"
  echo
  echo "Dry run complete. Re-run without --dry-run to write."
  exit 0
fi

mkdir -p "$DEST"
cp -f "$SRC/SKILL.md" "$DEST/SKILL.md"
for sub in scripts templates references; do
  [[ -d "$SRC/$sub" ]] && { rm -rf "$DEST/$sub"; cp -R "$SRC/$sub" "$DEST/$sub"; }
done
chmod +x "$DEST"/scripts/*.sh 2>/dev/null || true

echo "  installed -> $DEST"
echo
echo "Done. Verify with: hermes skills list | grep supergoal"
echo "Use it: say \"supergoal: <what you want built>\" or \"plan and ship X, don't stop until done\"."
