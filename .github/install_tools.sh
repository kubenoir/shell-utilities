#!/usr/bin/env bash
# Download the fixed versions of the check tools for Linux x86_64 and verify their SHA-256.
# Usage: .github/install_tools.sh DIRECTORY TOOL...
# Tools: shellcheck actionlint gitleaks lychee nvim-0.12 nvim-0.13 (starts as DIRECTORY/nvim-0.12/bin/nvim)
set -euo pipefail

download() { # name, URL, SHA-256; unpacks the archive into $work/name
  curl -fsSL --proto '=https' --retry 3 --retry-all-errors -o "$work/$1.tar.gz" "https://github.com/$2"
  echo "$3  $work/$1.tar.gz" | sha256sum --check --quiet
  mkdir "$work/$1"
  tar -xzf "$work/$1.tar.gz" -C "$work/$1"
}
program() { # name, path in the archive
  install -m 755 "$work/$1/$2" "$directory/$1"
}
neovim() { # name
  rm -rf "${directory:?}/$1"
  mv "$work/$1/nvim-linux-x86_64" "$directory/$1"
}

(( $# >= 2 )) || { sed -n '2,4s/^# //p' "$0" >&2; exit 2; }
mkdir -p "$1"
directory=$(cd "$1" && pwd)
shift
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

for tool in "$@"; do
  case $tool in
    shellcheck)
      download "$tool" koalaman/shellcheck/releases/download/v0.12.0/shellcheck-v0.12.0.linux.x86_64.tar.gz \
        11b3672390576d2dc9d7172d52d51a90f917100b07e0f840a1a96bcc6bc9294e
      program "$tool" shellcheck-v0.12.0/shellcheck
      ;;
    actionlint)
      download "$tool" rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_linux_amd64.tar.gz \
        8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8
      program "$tool" actionlint
      ;;
    gitleaks)
      download "$tool" gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_x64.tar.gz \
        551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb
      program "$tool" gitleaks
      ;;
    lychee)
      download "$tool" lycheeverse/lychee/releases/download/lychee-v0.24.2/lychee-x86_64-unknown-linux-gnu.tar.gz \
        1f4e0ef7f6554a6ed33dd7ac144fb2e1bbed98598e7af973042fc5cd43951c9a
      program "$tool" lychee-x86_64-unknown-linux-gnu/lychee
      ;;
    nvim-0.12)
      download "$tool" neovim/neovim/releases/download/v0.12.7/nvim-linux-x86_64.tar.gz \
        bb488a65a18b75c4bf35f128ac91b962eab845ba0e89685f33609b70f6090a12
      neovim "$tool"
      ;;
    nvim-0.13)
      download "$tool" neovim/neovim/releases/download/v0.13.0/nvim-linux-x86_64.tar.gz \
        c5729f72f4e1928b5a986237f6b9e0751471724734389c3d6110dab857a805a0
      neovim "$tool"
      ;;
    *)
      echo "Unknown tool: $tool" >&2
      exit 2
      ;;
  esac
  echo "Installed $tool"
done
