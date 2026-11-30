#!/usr/bin/env bash
# Copy a branch with every commit re-authored to your identity (keeps trailers such as
# "Co-Authored-By: Claude"), and prove the file contents did not change.
#
# Usage:  rig reauthor <repo-clone> <branch> "<Your Name>" "<your@email>" [base-ref]
# Example: rig reauthor ~/rig/work/myrepo build/001 "Jane Doe" "jane.doe@example.com" rig-src
#
# Why: agent commits are authored by "Claude <noreply@anthropic.com>". Many teams want the
# human who reviewed and pushes the work to be the author. The original branch is left
# untouched; the new branch is "<branch>-authored".
set -euo pipefail
[ $# -ge 4 ] || { sed -n '2,10p' "$0"; exit 1; }
REPO="$1"; BRANCH="$2"; NAME="$3"; EMAIL="$4"; BASE="${5:-rig-src}"
NEW="$BRANCH-authored"
cd "$REPO"
git show-ref --verify --quiet "refs/heads/$BRANCH" || { echo "No such branch: $BRANCH"; exit 1; }
git show-ref --verify --quiet "refs/heads/$BASE" || { echo "No such base ref: $BASE (pass it as the 5th argument)"; exit 1; }
if git show-ref --verify --quiet "refs/heads/$NEW"; then echo "$NEW already exists; stopping so nothing is overwritten"; exit 1; fi
[ -z "$(git status --porcelain)" ] || { echo "The clone has uncommitted changes; stopping"; exit 1; }

START="$(git branch --show-current)"
OLD_TREE="$(git rev-parse "$BRANCH^{tree}")"
git branch "$NEW" "$BRANCH"
git switch -q "$NEW"
git -c user.name="$NAME" -c user.email="$EMAIL" rebase -q "$BASE" \
  --exec 'git commit -q --amend --no-edit --reset-author'
NEW_TREE="$(git rev-parse 'HEAD^{tree}')"
[ -n "$START" ] && git switch -q "$START"

echo "old branch $BRANCH: $(git rev-parse --short "$BRANCH") (unchanged)"
echo "new branch $NEW: $(git rev-parse --short "$NEW")"
echo "old tree $OLD_TREE"
echo "new tree $NEW_TREE"
if [ "$OLD_TREE" = "$NEW_TREE" ]; then echo "TREES MATCH: file contents are byte-identical"; else echo "TREES DIFFER: do not use this branch"; exit 1; fi
git log "$BASE..$NEW" --format='%h  author: %an <%ae>%n      %s'
