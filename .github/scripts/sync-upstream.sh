#!/usr/bin/env bash
set -euo pipefail
repo=jaehanbyun/openboard
branch=sync/upstream
git fetch --no-tags https://github.com/igorsyrbu/openboard.git refs/heads/main
tip=$(git rev-parse FETCH_HEAD)
if ! git merge-base --is-ancestor origin/main "$tip"; then
  echo "::error::Fork main diverged from upstream. Inspect it manually."
  exit 1
fi
if [[ $(git rev-parse origin/main) != "$tip" ]]; then
  gh api "repos/$repo/merge-upstream" -X POST -f branch=main
  git fetch origin main
  [[ $(git rev-parse origin/main) == "$tip" ]] || exit 1
fi
if git merge-base --is-ancestor "$tip" origin/personal; then
  echo "personal already includes upstream $tip"
  exit 0
fi

pr=$(gh api -X GET "repos/$repo/pulls" -f state=open -f base=personal \
  -f head="jaehanbyun:$branch" --jq '.[0].number // empty')
if [[ $(git rev-parse --verify -q "origin/$branch" || true) != "$tip" ]]; then
  # A non-fast-forward push fails safely if someone is resolving conflicts.
  git push origin "$tip:refs/heads/$branch"
elif [[ -n $pr && $GITHUB_EVENT_NAME == schedule ]]; then
  echo "PR #$pr already tracks $tip"
  exit 0
fi
if [[ -z $pr ]]; then
  pr=$(gh api "repos/$repo/pulls" -f head="$branch" -f base=personal \
    -f title="Build: Sync upstream main into personal" \
    -f body='## What and why
Bring igorsyrbu/openboard main into the personal fork while preserving upstream history.

## Checklist
### Scope
- [ ] Review the upstream changes and any conflicts with personal features.
### Checks
- [ ] Core tests and Mac build pass in the Sync upstream run.
- [ ] Use Create a merge commit, then delete the sync branch.' --jq .number)
fi
echo "https://github.com/$repo/pull/$pr" | tee -a "$GITHUB_STEP_SUMMARY"
for _ in {1..12}; do
  result=$(gh api "repos/$repo/pulls/$pr" --jq \
    'if .mergeable == null then "pending" elif .mergeable then .merge_commit_sha else "conflict" end')
  case "$result" in
    pending) sleep 5 ;;
    conflict) echo "::error::Resolve conflicts on $branch in PR #$pr"; exit 1 ;;
    *) [[ $result =~ ^[0-9a-f]{40}$ ]] || exit 1
       echo "merge_sha=$result" >> "$GITHUB_OUTPUT"
       exit 0 ;;
  esac
done
echo "::error::Merge commit unavailable for PR #$pr. Rerun this workflow."
exit 1
