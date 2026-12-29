#!/usr/bin/env bash
# Keeps the last releases on a GitHub pre-release, so any of them can go back
# live without building it again. Workflow artifacts would expire.
#
#   tool/release_store.sh save <release folder>
#   tool/release_store.sh fetch <release id> <new folder>
#   tool/release_store.sh list
#   tool/release_store.sh prune
set -euo pipefail

tag=${RELEASE_TAG:-site-releases}
kept=${RELEASES_KEPT:-5}
id_pattern='^[0-9]{8}T[0-9]{6}Z-[0-9a-f]{7}$'

fail() {
  echo "$1" >&2
  exit 1
}

list() {
  gh release view "$tag" --json assets --jq '.assets[].name' 2>/dev/null |
    sed -n 's/\.tar\.gz$//p' | grep -E "$id_pattern" | sort -r || true
}

id_of() {
  sed -n 's/^  "id": "\(.*\)",$/\1/p' "$1/deploy-manifest.json"
}

save() {
  local release=${1:?release folder} id work
  id=$(id_of "$release")
  [[ $id =~ $id_pattern ]] || fail "$release has no release id."
  gh release view "$tag" >/dev/null 2>&1 ||
    gh release create "$tag" --prerelease --title 'Site releases' \
      --notes 'Built copies of the site, kept for rolling back. Not a version to install.'
  work=$(mktemp -d)
  tar -czf "$work/$id.tar.gz" -C "$release" .
  gh release upload "$tag" "$work/$id.tar.gz" --clobber
  rm -rf "$work"
  echo "Saved $id."
}

fetch() {
  local id=${1:?release id} folder=${2:?new folder} work
  [[ $id =~ $id_pattern ]] || fail "'$id' is not a release id. Try: $0 list"
  [ ! -e "$folder" ] || fail "$folder already exists."
  list | grep -qx "$id" || fail "There is no stored release $id. Try: $0 list"
  work=$(mktemp -d)
  gh release download "$tag" --pattern "$id.tar.gz" --dir "$work"
  mkdir -p "$work/release"
  tar -xzf "$work/$id.tar.gz" -C "$work/release"
  [ "$(id_of "$work/release")" = "$id" ] || fail "The stored release $id holds something else."
  mkdir -p "$(dirname "$folder")"
  mv "$work/release" "$folder"
  rm -rf "$work"
  echo "Fetched $id."
}

prune() {
  list | tail -n "+$((kept + 1))" | while read -r id; do
    gh release delete-asset "$tag" "$id.tar.gz" --yes
    echo "Removed $id."
  done
}

command=${1:-}
shift || true
case "$command" in
  save | fetch | list | prune) "$command" "$@" ;;
  *) fail "Use save, fetch, list or prune." ;;
esac
