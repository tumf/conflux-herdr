#!/bin/sh
set -eu

usage() {
  printf '%s\n' "usage: ./install.sh [--non-interactive] [--bin-dir DIR] [--libexec-dir DIR] [--real-cflx PATH]"
}

bin_dir=${HOME}/.local/bin
libexec_dir=${HOME}/.local/libexec/conflux-herder
real_cflx=

while [ "$#" -gt 0 ]; do
  case "$1" in
    --non-interactive) ;;
    --bin-dir)
      shift
      [ "$#" -gt 0 ] || { usage >&2; exit 2; }
      bin_dir=$1
      ;;
    --libexec-dir)
      shift
      [ "$#" -gt 0 ] || { usage >&2; exit 2; }
      libexec_dir=$1
      ;;
    --real-cflx)
      shift
      [ "$#" -gt 0 ] || { usage >&2; exit 2; }
      real_cflx=$1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
  shift
done

self=$0
while [ -L "$self" ]; do
  target=$(readlink "$self")
  case "$target" in
    /*) self=$target ;;
    *) self=$(dirname -- "$self")/$target ;;
  esac
done
script_dir=$(CDPATH= cd -- "$(dirname -- "$self")" && pwd -P)
mkdir -p "$bin_dir" "$libexec_dir"
bin_dir=$(CDPATH= cd -- "$bin_dir" && pwd -P)
libexec_dir=$(CDPATH= cd -- "$libexec_dir" && pwd -P)
shim_path=$bin_dir/cflx
installed_wrapper=$libexec_dir/cflx

if [ -z "$real_cflx" ]; then
  old_path=$PATH
  PATH=$(printf '%s' "$PATH" | tr ':' '\n' | while IFS= read -r entry; do
    [ -n "$entry" ] || entry=.
    [ "$entry/cflx" = "$shim_path" ] || printf '%s\n' "$entry"
  done | paste -sd ':' -)
  export PATH
  real_cflx=$(command -v cflx || true)
  PATH=$old_path
  export PATH
fi

if [ -z "$real_cflx" ] || [ ! -x "$real_cflx" ]; then
  printf '%s\n' "conflux-herder: install cflx first or pass --real-cflx PATH" >&2
  exit 1
fi

while [ -L "$real_cflx" ]; do
  target=$(readlink "$real_cflx")
  case "$target" in
    /*) real_cflx=$target ;;
    *) real_cflx=$(dirname -- "$real_cflx")/$target ;;
  esac
done
real_cflx=$(CDPATH= cd -- "$(dirname -- "$real_cflx")" && pwd -P)/$(basename -- "$real_cflx")
case "$real_cflx" in
  "$shim_path"|"$installed_wrapper"|"$script_dir/cflx")
    printf '%s\n' "conflux-herder: refusing to wrap itself" >&2
    exit 1
    ;;
esac

if [ -e "$shim_path" ] || [ -L "$shim_path" ]; then
  if [ ! -L "$shim_path" ]; then
    printf '%s\n' "conflux-herder: refusing to replace unmanaged path: $shim_path" >&2
    exit 1
  fi
  current_target=$(readlink "$shim_path")
  case "$current_target" in
    /*) ;;
    *) current_target=$bin_dir/$current_target ;;
  esac
  current_parent=$(dirname -- "$current_target")
  if [ -d "$current_parent" ]; then
    current_target=$(CDPATH= cd -- "$current_parent" && pwd -P)/$(basename -- "$current_target")
  fi
  case "$current_target" in
    "$installed_wrapper"|"$script_dir/cflx") ;;
    *)
      printf '%s\n' "conflux-herder: refusing to replace unmanaged symlink: $shim_path -> $current_target" >&2
      exit 1
      ;;
  esac
fi

mkdir -p "$bin_dir" "$libexec_dir"
wrapper_tmp=$libexec_dir/.cflx.$$
real_tmp=$libexec_dir/.real-cflx.$$
shim_tmp=$bin_dir/.cflx.$$
trap 'rm -f "$wrapper_tmp" "$real_tmp" "$shim_tmp"' EXIT HUP INT TERM
cp "$script_dir/cflx" "$wrapper_tmp"
chmod 755 "$wrapper_tmp"
printf '%s\n' "$real_cflx" > "$real_tmp"
chmod 600 "$real_tmp"
ln -s "$installed_wrapper" "$shim_tmp"
mv -f "$wrapper_tmp" "$installed_wrapper"
mv -f "$real_tmp" "$libexec_dir/real-cflx"
mv -f "$shim_tmp" "$shim_path"
trap - EXIT HUP INT TERM

printf '%s\n' "installed: $shim_path"
printf '%s\n' "real cflx: $real_cflx"
case :$PATH: in
  *:"$bin_dir":*) ;;
  *) printf '%s\n' "warning: add $bin_dir before the real cflx directory in PATH" >&2 ;;
esac
