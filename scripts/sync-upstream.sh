#!/usr/bin/env bash
# Snapshot an upstream release tag into this fork's main branch.
#
#   scripts/sync-upstream.sh <tag> <tag-sha>
#
# Only upstream release tags are followed. main's tree is the tag's tree plus
# this fork's overlay files (scripts/fork-overlay.txt), with the fork's own
# workflows and packaging scripts; no patches are carried by this fork.
# `.upstream-baseline` records the upstream commit used for the snapshot.
set -euo pipefail

tag=${1:?usage: sync-upstream.sh <tag> <tag-sha>}
upstream=${2:?usage: sync-upstream.sh <tag> <tag-sha>}

cd "${GITHUB_WORKSPACE:-$(git rev-parse --show-toplevel)}"
git fetch --no-tags origin '+refs/heads/main:refs/remotes/origin/main'
git config user.name >/dev/null 2>&1 || git config user.name 'github-actions[bot]'
git config user.email >/dev/null 2>&1 || git config user.email '41898282+github-actions[bot]@users.noreply.github.com'

git checkout -q -B main refs/remotes/origin/main
git read-tree --reset -u "$upstream"
git show refs/remotes/origin/main:scripts/fork-overlay.txt | grep -v '^[[:space:]]*$' | while read -r path; do
  rm -rf -- "$path"
  git checkout refs/remotes/origin/main -- "$path"
done
printf '%s\n' "$upstream" > .upstream-baseline
git add -A
if git diff --cached --quiet; then
  echo "main: tree already matches upstream $tag ($(git rev-parse --short "$upstream")); nothing to push."
  exit 0
fi

old=$(git rev-parse HEAD)
tree=$(git write-tree)
if [ "$old" = "$upstream" ]; then
  commit=$(printf 'sync: snapshot upstream %s + fork overlay\n' "$tag" | git commit-tree "$tree" -p "$old")
else
  commit=$(printf 'sync: snapshot upstream %s + fork overlay\n' "$tag" | git commit-tree "$tree" -p "$old" -p "$upstream")
fi
git reset -q --soft "$commit"

if [ -n "${FORK_TOKEN:-}" ]; then
  git config --unset-all http.https://github.com/.extraheader 2>/dev/null || true
  askpass=$(mktemp)
  printf '#!/bin/sh\nprintf "%%s\\n" %q\n' "$FORK_TOKEN" > "$askpass"
  chmod 700 "$askpass"
  GIT_ASKPASS="$askpass" GIT_TERMINAL_PROMPT=0 \
    git -c credential.helper= \
      push "https://x-access-token@github.com/${GITHUB_REPOSITORY:-mlfc666/godwit-builds}.git" \
        "HEAD:refs/heads/main"
  rc=$?
  rm -f "$askpass"
  exit "$rc"
else
  git -c credential.helper= push "https://x-access-token@github.com/${GITHUB_REPOSITORY:-mlfc666/godwit-builds}.git" "HEAD:refs/heads/main"
fi
