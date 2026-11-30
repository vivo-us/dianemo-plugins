#!/usr/bin/env bash
#
# Makes .github/workflows/publish.yml the npm trusted publisher of every
# package under packages/, so CI can publish them with no token.
#
#   scripts/trust-publishers.sh             # every package
#   scripts/trust-publishers.sh --dry-run   # report, change nothing
#   scripts/trust-publishers.sh @dianemo/plugin-fedex @dianemo/plugin-ups
#   scripts/trust-publishers.sh --replace   # first revoke a publisher that names another repository
#
# --replace is for after the repository moves (it moved from dianemo/dianemo-plugins to
# vivo-us/dianemo-plugins): for each package it revokes the GitHub publisher that names a
# repository other than $REPO, then adds this one. A publisher it can't read is left alone
# and the package is reported.
#
# Needs npm 11.15 or later (set NPM to use another, e.g. NPM="npx -y npm@latest") and
# `npm login` on an account with 2FA. The first
# package opens npm's 2FA page: tick "skip two-factor authentication for the
# next 5 minutes" there and the rest go through unprompted.
#
# Safe to run again. npm allows one publisher per package and refuses a
# second, so without --replace a package that already has one is reported and
# left as it is.
set -uo pipefail

REPO="vivo-us/dianemo-plugins"
WORKFLOW="publish.yml"
NPM="${NPM:-npm}"

cd "$(dirname "$0")/.." || exit 1

dry_run=""
replace=""
packages=()
for arg in "$@"; do
  case "$arg" in
    --dry-run) dry_run=1 ;;
    --replace) replace=1 ;;
    *) packages+=("$arg") ;;
  esac
done
if [ ${#packages[@]} -eq 0 ]; then
  while read -r name _; do packages+=("$name"); done \
    < <(node scripts/release-versions.mjs)
fi

if ! $NPM whoami >/dev/null 2>&1; then
  echo "Not logged in to npm. Run 'npm login' first." >&2
  exit 1
fi

# npm asks for 2FA on trust operations, and only an interactive call can show its
# browser prompt, where "skip two-factor authentication for the next 5 minutes" lets
# the captured calls below through. So list the first package interactively first.
if [ -n "$replace" ]; then
  echo "npm may ask you to confirm with 2FA; tick \"skip for the next 5 minutes\"."
  if ! $NPM trust list "${packages[0]}"; then
    echo "Could not list ${packages[0]}'s publishers; fix that first." >&2
    exit 1
  fi
  echo
fi

errors=$(mktemp)
trap 'rm -f "$errors"' EXIT

failed=()
for name in "${packages[@]}"; do
  # npm can only attach a publisher to a package that exists.
  if ! $NPM view "$name" name >/dev/null 2>&1; then
    echo "skip  $name: not on npm yet; publish it once by hand first"
    failed+=("$name")
    continue
  fi
  if [ -n "$replace" ]; then
    # The ids of GitHub publishers that name a repository other than $REPO.
    if ! listing=$($NPM trust list "$name" --json 2>"$errors"); then
      echo "fail  $name: could not list its publishers:"
      sed 's/^/        /' "$errors" | tail -5
      failed+=("$name")
      continue
    fi
    if ! stale=$(REPO="$REPO" node -e '
      const want = process.env.REPO.toLowerCase();
      const data = JSON.parse(require("fs").readFileSync(0, "utf8"));
      const list = Array.isArray(data) ? data : data.trustedPublishers ?? data.objects ?? [];
      if (!Array.isArray(list)) process.exit(2);
      for (const t of list) {
        const text = JSON.stringify(t).toLowerCase();
        if (!text.includes("github") || text.includes(want)) continue;
        if (!t.id) process.exit(3);
        console.log(t.id);
      }' <<<"$listing"); then
      echo "fail  $name: unexpected 'npm trust list' output; check it with $NPM trust list $name"
      failed+=("$name")
      continue
    fi
    for id in $stale; do
      echo "revoke $name $id"
      if [ -z "$dry_run" ] && ! $NPM trust revoke "$name" --id="$id" --yes; then
        failed+=("$name")
        continue 2
      fi
    done
  fi
  echo "trust $name"
  if ! $NPM trust github "$name" --repo "$REPO" --file "$WORKFLOW" \
    --allow-publish --yes ${dry_run:+--dry-run}; then
    failed+=("$name")
  fi
  # npm's own advice for bulk runs, to stay under its rate limit.
  sleep 2
done

echo
if [ ${#failed[@]} -eq 0 ]; then
  echo "All ${#packages[@]} packages trust $REPO/.github/workflows/$WORKFLOW."
else
  echo "${#failed[@]} of ${#packages[@]} need a look (an existing publisher also lands here):"
  printf '  %s\n' "${failed[@]}"
  echo "Check one with: $NPM trust list <package>"
  exit 1
fi
