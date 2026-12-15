#!/usr/bin/env bash
set -uo pipefail

usage() {
  echo "usage: stack-catchup.sh <pr> | --merged <base-pr>..." >&2
  echo "Run from the PR's checkout. Records each squash- or rebase-merged base PR as merged, so the next merge of the new base is clean." >&2
  exit 2
}
fail() { echo "FAIL $*" >&2; exit 2; }
conflict() {
  [[ -e "$(git rev-parse --git-path MERGE_HEAD)" ]] || fail "$1 did not start"
  echo "CONFLICT $1. Resolve it, commit, then run this again." >&2
  exit 1
}
is_ancestor() { git merge-base --is-ancestor "$1" "$2" 2>/dev/null; }

(($#)) || usage
[[ $1 == -h || $1 == --help ]] && usage
git rev-parse --git-dir >/dev/null 2>&1 || fail "not in a git checkout"
[[ -e "$(git rev-parse --git-path MERGE_HEAD)" ]] && fail "a merge is in progress"
git diff --quiet HEAD || fail "uncommitted changes"
read -r owner name < <(gh repo view --json owner,name --jq '"\(.owner.login) \(.name)"') || fail "no GitHub repo"

seen=" "
former_bases() {
  local refs ref nums n
  refs="$(gh api graphql -F n="$1" -f o="$owner" -f r="$name" -f query='
    query($o: String!, $r: String!, $n: Int!) {
      repository(owner: $o, name: $r) { pullRequest(number: $n) {
        timelineItems(itemTypes: [BASE_REF_CHANGED_EVENT, AUTOMATIC_BASE_CHANGE_SUCCEEDED_EVENT], first: 100) {
          nodes {
            ... on BaseRefChangedEvent { previousRefName }
            ... on AutomaticBaseChangeSucceededEvent { oldBase } } } } } }' \
    --jq '.data.repository.pullRequest.timelineItems.nodes[] | .previousRefName // .oldBase')" || fail "cannot read the base changes of #$1"
  for ref in $refs; do
    nums="$(gh pr list --head "$ref" --state merged --json number --jq '.[].number')" || fail "cannot look up $ref"
    for n in $nums; do
      [[ $seen == *" $n "* ]] && continue
      seen="$seen$n "
      former_bases "$n"
      echo "$n"
    done
  done
}

if [[ $1 == --merged ]]; then
  shift
  (($#)) || usage
  list="$(for m in "$@"; do former_bases "$m" || exit 2; echo "$m"; done)" || exit 2
else
  list="$(former_bases "$1")" || exit 2
fi
merged=($list)

((${#merged[@]})) || { echo "OK no merged base PR"; exit 0; }

stacked() {
  local b
  for b in $(git merge-base --all HEAD "$H"); do is_ancestor "$b" "$M" || return 0; done
  return 1
}

for m in "${merged[@]}"; do
  read -r state M H _ < <(gh pr view "$m" --json state,mergeCommit,headRefOid \
    --jq '"\(.state) \(.mergeCommit.oid // "-") \(.headRefOid)"') || fail "cannot read #$m"
  [[ $state == MERGED ]] || { echo "SKIP #$m is $state"; continue; }
  is_ancestor "$M" HEAD && { echo "OK #$m already recorded"; continue; }
  git fetch -q "${STACK_REMOTE:-origin}" "$M" "refs/pull/$m/head" || fail "cannot fetch #$m"
  stacked || { echo "SKIP not stacked on #$m"; continue; }

  own="$(git log --no-merges --format='%ae %at %s' "$H" --not "$M")"
  k=0
  while c="$(git rev-parse -q --verify "$M~$k")" && grep -qxF -- "$(git log -1 --format='%ae %at %s' "$c")" <<<"$own"; do k=$((k + 1)); done
  ((k)) || k=1
  P="$(git rev-parse "$M~$k")"
  [[ "$(git merge-tree --write-tree "$P" "$H" 2>/dev/null | head -1)" == "$(git rev-parse "$M^{tree}")" ]] || fail "#$m is not a squash or rebase merge of its head"

  is_ancestor "$H" HEAD || git merge --no-edit -m "Merge the final head of #$m" "$H" || conflict "merging the final head of #$m"
  is_ancestor "$P" HEAD || git merge --no-edit -m "Merge the base of #$m before it merged" "$P" || conflict "merging the base of #$m before it merged"
  git merge --no-edit -s ours -m "Record #$m as merged" "$M" >/dev/null || fail "cannot record #$m"
  echo "OK recorded #$m"
done
