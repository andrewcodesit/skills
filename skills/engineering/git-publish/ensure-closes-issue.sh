#!/usr/bin/env bash
# Makes the current branch's MR/PR close the issue its branch is named after.
#
# A branch named `<n>-slug` belongs to issue #n. When that issue exists in the same project, the
# MR/PR description must reference it with `Closes #<n>`, so the merge closes the issue. This is the
# only description content git-publish ever writes. Idempotent: an existing closing reference
# (close/closes/closed/fix/fixes/fixed/resolve/resolves/resolved #n) is left as is, and other
# description text is kept.
#
# Usage: ensure-closes-issue.sh [<mr-iid | pr-number>]
#   Without an argument, the open MR/PR of the current branch is used. With one, the issue number
#   comes from that MR/PR's source branch, so it works from any checkout of the repository.
# Prints `Closes #<n>` when the reference is in place, `no-issue` when the branch carries no
# existing issue number. Exits non-zero only on an API failure or a missing MR/PR.
set -euo pipefail

remote=$(git remote get-url origin)
number=${1:-}

# Sets $issue from a branch name, or exits with `no-issue`.
issue_from_branch() {
  if [[ ! $1 =~ ^([0-9]+)- ]]; then
    echo "no-issue"
    exit 0
  fi
  issue=${BASH_REMATCH[1]}
  closing="(close[sd]?|fix(e[sd])?|resolve[sd]?):?[[:space:]]+#${issue}([^0-9]|$)"
}

if [[ $remote == *gitlab.com* ]]; then
  path=$(sed -E 's#^(git@gitlab\.com:|https://gitlab\.com/)##; s#\.git$##' <<<"$remote")
  project=$(jq -rn --arg p "$path" '$p|@uri')

  if [[ -z $number ]]; then
    branch=$(git branch --show-current)
    number=$(glab api "projects/$project/merge_requests?state=opened&source_branch=$(jq -rn --arg b "$branch" '$b|@uri')" | jq -r '.[0].iid // empty')
    [[ -n $number ]] || { echo "No open MR for branch $branch" >&2; exit 1; }
  fi
  mr=$(glab api "projects/$project/merge_requests/$number")
  issue_from_branch "$(jq -r .source_branch <<<"$mr")"

  if ! glab api "projects/$project/issues/$issue" >/dev/null 2>&1; then
    echo "no-issue"
    exit 0
  fi

  description=$(jq -r '.description // ""' <<<"$mr")
  if ! grep -qiE "$closing" <<<"$description"; then
    if [[ -n ${description//[[:space:]]/} ]]; then
      description="${description}"$'\n\n'"Closes #${issue}"
    else
      description="Closes #${issue}"
    fi
    # -f sends the value verbatim; -F would read a value starting with "@" from a local file.
    glab api "projects/$project/merge_requests/$number" -X PUT -f "description=$description" >/dev/null
  fi

elif [[ $remote == *github.com* ]]; then
  repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner)

  if [[ -z $number ]]; then
    branch=$(git branch --show-current)
    number=$(gh pr list --head "$branch" --state open --json number --jq '.[0].number // empty')
    [[ -n $number ]] || { echo "No open PR for branch $branch" >&2; exit 1; }
  fi
  pr=$(gh api "repos/$repo/pulls/$number")
  issue_from_branch "$(jq -r .head.ref <<<"$pr")"

  # The issues endpoint also returns pull requests; only a real issue counts.
  if ! gh api "repos/$repo/issues/$issue" --jq 'if .pull_request then error("pr") else .number end' >/dev/null 2>&1; then
    echo "no-issue"
    exit 0
  fi

  body=$(jq -r '.body // ""' <<<"$pr")
  if ! grep -qiE "$closing" <<<"$body"; then
    if [[ -n ${body//[[:space:]]/} ]]; then
      body="${body}"$'\n\n'"Closes #${issue}"
    else
      body="Closes #${issue}"
    fi
    gh api "repos/$repo/pulls/$number" -X PATCH -f "body=$body" >/dev/null
  fi

else
  echo "Unsupported remote: $remote" >&2
  exit 1
fi

echo "Closes #${issue}"
