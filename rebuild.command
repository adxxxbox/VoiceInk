#!/bin/zsh
# Double-click in Finder: sync with the original project, and rebuild VoiceInk only if something changed.

cd "$(dirname "$0")"

TITLE="VoiceInk Rebuild"
APP="$HOME/Downloads/VoiceInk.app"

notify() {  # notify "message" [sound]
  osascript -e "display notification \"$1\" with title \"$TITLE\" ${2:+sound name \"$2\"}"
}
fail() {
  echo ""; echo "ERROR: $1"
  notify "$1" "Basso"
  exit 1
}

# 1. Sync with upstream (Beingpax/VoiceInk)
echo "==> Fetching upstream..."
notify "Syncing with upstream..."
git fetch upstream || fail "Could not fetch upstream. Check your internet connection."

BEFORE=$(git rev-parse HEAD)
git merge --no-edit upstream/main || { git merge --abort 2>/dev/null; fail "Merge conflict with upstream. Resolve it manually in the repo."; }
AFTER=$(git rev-parse HEAD)

echo "==> Pushing to your fork (origin)..."
git push origin main || echo "WARNING: push to origin failed (build will still continue)."

# 2. Decide whether to build
if [[ "$BEFORE" == "$AFTER" && -d "$APP" ]]; then
  echo ""; echo "Already up to date — no rebuild needed."
  notify "Already up to date. No rebuild needed." "Glass"
  exit 0
fi

if [[ "$BEFORE" != "$AFTER" ]]; then
  COUNT=$(git rev-list --count "$BEFORE..$AFTER")
  echo ""; echo "==> $COUNT new commit(s) pulled from upstream:"
  git log --oneline "$BEFORE..$AFTER"
  notify "$COUNT new commit(s) pulled. Building..."
else
  echo ""; echo "==> App not found in ~/Downloads. Building..."
  notify "App not found. Building..."
fi

# 3. Build
echo ""
make local || fail "Build failed. See the Terminal window for details."

# 4. Launch
echo ""; echo "==> Launching $APP..."
open "$APP"
notify "Build succeeded. VoiceInk launched." "Glass"
echo ""; echo "Done. You can close this window."
