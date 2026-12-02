#!/usr/bin/env bash

# pass sources this extension and supplies PREFIX.
pass_fzf() {
  local selected
  if ! IFS= read -r -d '' selected < <(
    find "${PREFIX:?pass did not set PREFIX}/" -type f -name '*.gpg' -printf '%P\0' |
      sed -z 's/\.gpg$//' |
      fzf --read0 --print0 --prompt='pass> ' --height=40% --layout=reverse
  ); then
    return 0
  fi
  pass show --clip -- "$selected"
}

pass_fzf
