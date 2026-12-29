# shellcheck shell=bash
# kubenoir: dark colours for fzf with the colours of www.bereslaszlo.hu
# Source this file from ~/.bashrc or ~/.zshrc. It appends to FZF_DEFAULT_OPTS, once.
# SPDX-License-Identifier: MIT
case "${FZF_DEFAULT_OPTS-}" in
  *'fg:#e8edf2,bg:#0b0f14,'*) ;;
  *)
    FZF_DEFAULT_OPTS="${FZF_DEFAULT_OPTS:+$FZF_DEFAULT_OPTS }--color=fg:#e8edf2,bg:#0b0f14,hl:#ff9f1c"
    FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --color=fg+:#e8edf2,bg+:#183a36,hl+:#ffc46b,gutter:#0b0f14"
    FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --color=query:#e8edf2,prompt:#36d399,pointer:#36d399,marker:#ff9f1c"
    FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --color=info:#7c8b9c,spinner:#ff9f1c,header:#8fbbe8,label:#36d399"
    FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --color=border:#5c6b7c,separator:#5c6b7c,scrollbar:#5c6b7c"
    export FZF_DEFAULT_OPTS
    ;;
esac
