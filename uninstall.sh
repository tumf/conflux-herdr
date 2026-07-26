#!/bin/sh
set -eu

bin_dir=${HOME}/.local/bin
libexec_dir=${HOME}/.local/libexec/conflux-herder
while [ "$#" -gt 0 ]; do
  case "$1" in
    --bin-dir)
      shift
      [ "$#" -gt 0 ] || exit 2
      bin_dir=$1
      ;;
    --libexec-dir)
      shift
      [ "$#" -gt 0 ] || exit 2
      libexec_dir=$1
      ;;
    *) exit 2 ;;
  esac
  shift
done

[ -d "$bin_dir" ] || exit 0
bin_dir=$(CDPATH= cd -- "$bin_dir" && pwd -P)
if [ -d "$libexec_dir" ]; then
  libexec_dir=$(CDPATH= cd -- "$libexec_dir" && pwd -P)
else
  case "$libexec_dir" in
    /*) ;;
    *) libexec_dir=$PWD/$libexec_dir ;;
  esac
fi
shim_path=$bin_dir/cflx
installed_wrapper=$libexec_dir/cflx
if [ -L "$shim_path" ] && [ "$(readlink "$shim_path")" = "$installed_wrapper" ]; then
  rm "$shim_path"
  printf '%s\n' "removed: $shim_path"
fi
if [ -d "$libexec_dir" ]; then
  rm -f "$libexec_dir/cflx" "$libexec_dir/real-cflx"
  rmdir "$libexec_dir" 2>/dev/null || true
fi
