#!/usr/bin/env bash
set -eu

cd "$(dirname "$0")/.."
bundler=bundle
if ! command -v bundle >/dev/null && command -v bundle3.2 >/dev/null; then
    bundler=bundle3.2
fi

# Keep the production check separate from the running preview.
destination="$(mktemp -d)"
trap 'rm -rf "$destination"' EXIT
JEKYLL_ENV=production "$bundler" exec jekyll build --destination "$destination"
"$bundler" exec htmlproofer "$destination" --disable-external
