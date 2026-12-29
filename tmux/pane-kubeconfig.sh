# shellcheck shell=bash
# Optional, for bash and zsh: tells the status line of tmux which KUBECONFIG the shell
# in this pane uses. Source this file at the end of ~/.bashrc or ~/.zshrc.
# SPDX-License-Identifier: MIT

# Runs before each prompt. It does not remember the last value, because a nested shell in
# the same pane may have reported another one since; the call takes a few milliseconds.
_kubenoir_kubeconfig() {
  local code=$?
  tmux set-option -p -t "$TMUX_PANE" @kubeconfig "${KUBECONFIG:-$HOME/.kube/config}" 2>/dev/null
  # The prompt may still want to show the exit code of the last command
  return "$code"
}

if [ -n "${TMUX-}" ] && [ -n "${TMUX_PANE-}" ]; then
  if [ -n "${ZSH_VERSION-}" ]; then
    autoload -Uz add-zsh-hook
    add-zsh-hook precmd _kubenoir_kubeconfig
  else
    case "${PROMPT_COMMAND-}" in
      *_kubenoir_kubeconfig*) ;;
      *) PROMPT_COMMAND="${PROMPT_COMMAND:+$PROMPT_COMMAND$'\n'}_kubenoir_kubeconfig" ;;
    esac
  fi
fi
