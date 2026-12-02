#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 1 || ($1 != fmt && $1 != chk) ]]; then
  printf 'Usage: %s {fmt|chk}\n' "$0" >&2
  exit 2
fi

cd "$(git rev-parse --show-toplevel)"
collect_files() {
  git ls-files --cached --others --exclude-standard -z -- "$@"
}

mapfile -d '' -t md_files < <(collect_files '*.md' '*.markdown')
mapfile -d '' -t sh_files < <(collect_files '*.sh' '*.bash' '.envrc')
md_options=(--wrap 88)
sh_options=(-ln bash -i 2 -ci)

if [[ $1 == fmt ]]; then
  cargo fmt --all
  if ((${#md_files[@]})); then
    mdformat "${md_options[@]}" -- "${md_files[@]}"
  fi
  if ((${#sh_files[@]})); then
    shfmt "${sh_options[@]}" -w -- "${sh_files[@]}"
  fi
else
  cargo fmt --all --check
  if ((${#md_files[@]})); then
    mdformat "${md_options[@]}" --check -- "${md_files[@]}"
  fi
  if ((${#sh_files[@]})); then
    shfmt "${sh_options[@]}" -d -- "${sh_files[@]}"
    shellcheck -s bash -- "${sh_files[@]}"
  fi
  cargo clippy --locked --all-targets -- -D warnings
fi
