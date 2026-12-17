#!/usr/bin/env bash
set -eu

cd "$(dirname "$0")/.."
bundler=bundle
if ! command -v bundle >/dev/null && command -v bundle3.2 >/dev/null; then
    bundler=bundle3.2
fi

exec "$bundler" exec jekyll serve --livereload "$@"
