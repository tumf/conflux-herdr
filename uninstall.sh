#!/bin/sh
set -eu

herdr_bin=${HERDR_BIN_PATH:-$(command -v herdr || true)}
if [ -z "$herdr_bin" ]; then
  printf '%s\n' "conflux-herdr: herdr is not installed" >&2
  exit 127
fi

"$herdr_bin" plugin unlink tumf.cflx
