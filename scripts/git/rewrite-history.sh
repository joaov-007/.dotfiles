#!/usr/bin/env bash
# Safely rewrite unpushed commits on a branch into a new linear series.
#
# Usage: rewrite-history.sh [--dry-run] BASE BRANCH PLAN
#
# BASE    commit the rewritten range starts after (e.g. origin/dev)
# BRANCH  local branch to rewrite (e.g. dev)
# PLAN    file with one entry per new commit, in the order you want:
#
#           # comments and blank lines are ignored
#           pick <sha>[,<sha>...] <commit-message-file>
#
#         Every commit in BASE..BRANCH must be used exactly once.
#         Several shas on one line are applied together as one commit.
#
# Safety checks before anything is changed:
#   - working tree has no tracked changes (untracked files are fine)
#   - BASE is an ancestor of BRANCH
#   - no merge commits in the range
#   - no commit in the range is already on a remote (never rewrite pushed work)
#   - every sha exists in the range, exactly once; no commit is missing
#   - every message is Conventional Commits and the subject is <= 72 chars
#
# Safety during the rewrite:
#   - BRANCH is backed up to BRANCH-backup-<timestamp> first
#   - on any error (conflict, empty commit, ...) BRANCH is restored
#   - the final tree must be identical to the original tip, or it is restored
#
# Never pushes. After a successful run, push yourself with:
#   git push --force-with-lease origin BRANCH
set -Eeuo pipefail

die() { echo "error: $*" >&2; exit 1; }

dry=0
if [[ "${1:-}" == "--dry-run" ]]; then dry=1; shift; fi
[[ $# -eq 3 ]] || die "usage: $0 [--dry-run] BASE BRANCH PLAN"
base=$1 branch=$2 plan=$3

[[ -f $plan ]] || die "plan not found: $plan"
git rev-parse --verify -q "$base^{commit}" >/dev/null || die "unknown base: $base"
git rev-parse --verify -q "refs/heads/$branch" >/dev/null || die "no local branch: $branch"
if ! git diff --quiet || ! git diff --cached --quiet; then
  die "tracked changes present; commit or stash first"
fi
git merge-base --is-ancestor "$base" "$branch" || die "$base is not an ancestor of $branch"

range=$(git rev-list --reverse "$base..$branch")
[[ -n $range ]] || die "nothing to rewrite: $base..$branch is empty"

if [[ -n $(git rev-list --merges "$base..$branch") ]]; then
  die "range contains merge commits; this helper only handles linear ranges"
fi

pushed=$(comm -12 <(sort <<<"$range") <(git rev-list --remotes | sort))
if [[ -n $pushed ]]; then
  die "refusing to rewrite commits already on a remote:
$(while read -r s; do git log -1 --oneline "$s"; done <<<"$pushed")"
fi

declare -A in_range=() used=()
while read -r sha; do in_range[$sha]=1; done <<<"$range"

# Parse and validate the plan completely before touching the repo.
entries=()   # "sha1 sha2|msgfile"
msgre='^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(\([a-z0-9._/-]+\))?!?: .+'
while IFS= read -r line || [[ -n $line ]]; do
  line=${line%%#*}
  [[ -z ${line//[[:space:]]/} ]] && continue
  read -r kw shas msg <<<"$line"
  [[ $kw == pick && -n ${shas:-} && -n ${msg:-} ]] || die "bad plan line: $line"
  [[ -f $msg ]] || die "message file not found: $msg"

  subject=$(head -n1 "$msg")
  [[ $subject =~ $msgre ]] || die "not Conventional Commits: '$subject'"
  (( ${#subject} <= 72 )) || die "subject longer than 72 chars: '$subject'"

  full=()
  IFS=, read -ra parts <<<"$shas"
  for p in "${parts[@]}"; do
    s=$(git rev-parse --verify -q "$p^{commit}") || die "unknown commit: $p"
    [[ -n ${in_range[$s]:-} ]] || die "$p is not in $base..$branch"
    [[ -z ${used[$s]:-} ]] || die "$p used more than once"
    used[$s]=1
    full+=("$s")
  done
  entries+=("${full[*]}|$msg")
done <"$plan"

for s in $range; do
  [[ -n ${used[$s]:-} ]] || die "commit missing from plan: $(git log -1 --oneline "$s")"
done

info() { echo "==> $*"; }
info "plan ok: ${#entries[@]} commits from $(wc -w <<<"$range") in $base..$branch"
for e in "${entries[@]}"; do
  msg=${e#*|}
  echo "    $(head -n1 "$msg")"
done

if (( dry )); then
  info "dry run: nothing changed"
  exit 0
fi

tip=$(git rev-parse "$branch")
backup="$branch-backup-$(date +%Y%m%d-%H%M%S)"
git branch "$backup" "$tip"
info "backup: $backup -> $(git rev-parse --short "$tip")"

restore() {
  git cherry-pick --quit >/dev/null 2>&1 || true
  git reset -q --hard "$tip"
  echo "restored $branch to $(git rev-parse --short "$tip"); backup kept as $backup" >&2
}
rewriting=0
on_err() {
  local rc=$?
  if (( rewriting )); then restore; fi
  exit "$rc"
}
trap on_err ERR

git checkout -q "$branch"
rewriting=1
git reset -q --hard "$base"

for e in "${entries[@]}"; do
  shas=${e%%|*}
  msg=${e#*|}
  # shellcheck disable=SC2086
  git cherry-pick --no-commit $shas >/dev/null
  git commit -q -F "$msg"
done
rewriting=0

if ! git diff --quiet "$tip" "$branch"; then
  restore
  die "final tree differs from original tip; this should not happen"
fi

info "done: $branch rewritten, tree identical to $backup"
git log --oneline --graph "$base..$branch"
echo "push when ready: git push --force-with-lease origin $branch"
