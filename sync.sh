#!/usr/bin/env bash
# Resolve once so all six binaries have the same source, version and build code.
set -euo pipefail
target=${1:-daily}
branch=master
if [[ "$target" == daily ]]; then
  branch=nightly
  # A failed lookup must fail the sync, not trigger a duplicate publication.
  published=$(gh api "repos/$GITHUB_REPOSITORY/releases?per_page=100" \
    --jq '.[] | select(.draft == false) | .tag_name')
  # An explicit first run can bootstrap from master before the next nightly.
  if [[ "${GITHUB_EVENT_NAME:-}" == workflow_dispatch && -z "$published" ]]; then
    branch=master
  fi
fi
source_sha=$(gh api "repos/iebb/mithka/commits/$branch" --jq .sha)
[[ "$source_sha" =~ ^[a-f0-9]{40}$ ]]
version=$(gh api "repos/iebb/mithka/contents/pubspec.yaml?ref=$source_sha" \
  -H 'Accept: application/vnd.github.raw+json' | sed -nE 's/^version: +([0-9]+\.[0-9]+\.[0-9]+).*/\1/p')
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
echo "Source: iebb/mithka@$source_sha ($branch, $version)"
if [[ "$target" == daily ]]; then
  if grep -Fxq "v$version" <<< "$published"; then
    echo "Already published v$version"
    echo 'skip=true' >> "$GITHUB_OUTPUT"
    exit 0
  fi
  feed=$(gh api "repos/iebb/mithka/contents/lib/update/release_feed.dart?ref=$source_sha" \
    -H 'Accept: application/vnd.github.raw+json')
  if [[ "$feed" != *MITHKA_UPDATE_REPOSITORY* ]]; then
    echo "Waiting for upstream nightly to support the update repository"
    echo 'skip=true' >> "$GITHUB_OUTPUT"
    exit 0
  fi
  targets='["android-arm64","android-arm","ios","macos","linux-x64","windows-x64"]'
else
  targets=$(jq -cn --arg target "$target" '[$target]')
fi
{
  echo "sha=$source_sha"
  echo "version=$version"
  echo "targets=$targets"
} >> "$GITHUB_OUTPUT"
