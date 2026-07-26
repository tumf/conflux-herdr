#!/bin/sh
set -eu

herdr_bin=${HERDR_BIN_PATH:-$(command -v herdr || true)}
if [ -z "$herdr_bin" ]; then
  printf '%s\n' "conflux-herdr: herdr is not installed" >&2
  exit 127
fi

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
"$herdr_bin" plugin link "$script_dir"
