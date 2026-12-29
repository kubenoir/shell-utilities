#!/usr/bin/env bash
# Prints the Git branch and the Kubernetes context of a pane for the status line of tmux.
# Usage: kubenoir-status.sh PANE_ID
#
# Branch names, context names and paths are untrusted. tmux expands #{...}, #[...] and
# strftime sequences in the output of this script, so clean() lets only harmless
# characters through.
# SPDX-License-Identifier: MIT
set -u
# Bytes instead of characters, except for the words that mean production
locale=${LC_ALL:-${LC_CTYPE:-${LANG-}}}
[[ $locale == *[Uu][Tt][Ff]*8 ]] || locale=C.UTF-8
LC_ALL=C
export LC_ALL

max_length=32
production_words='prod production prd live'

# Print $1 on one line, with everything but a few safe characters replaced. Long names
# lose their middle, because the end often tells the environment.
clean() {
  local value=${1//[^A-Za-z0-9._\/@:+=*?-]/_}
  if ((${#value} > max_length)); then
    value="${value:0:14}...${value: -15}"
  fi
  printf '%s' "$value"
}

# Hide the 12 digits of an AWS account ID in the name $1
hide_account() {
  local name=" $1 " account='^(.*[^0-9])[0-9]{12}([^0-9].*)$'
  while [[ $name =~ $account ]]; do
    name="${BASH_REMATCH[1]}***${BASH_REMATCH[2]}"
  done
  name=${name# }
  printf '%s' "${name% }"
}

# A pipe among the files of a repository would block Git for ever
run_git() {
  if command -v timeout >/dev/null; then
    timeout 1 git "$@" 2>/dev/null
  else
    git "$@" 2>/dev/null
  fi
}

git_branch() {
  local ref
  # symbolic-ref and rev-parse only read HEAD: no index refresh, no fsmonitor, no hooks.
  # The variables would point Git to another repository than that of the pane.
  unset GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR
  export GIT_NO_LAZY_FETCH=1 GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0
  if ref=$(run_git -C "$1" symbolic-ref --quiet HEAD); then
    printf '%s' "${ref#refs/heads/}"
  elif ref=$(run_git -C "$1" rev-parse --verify --quiet HEAD); then
    printf '@%s' "${ref:0:7}"
  fi
}

# Print the current-context of one kubeconfig in YAML, and nothing else from the file
read_context() {
  awk '
    /^(current-context|"current-context"|\047current-context\047):/ {
      sub(/^[^:]*:[ \t]*/, "")
      sub(/\r$/, "")
      quote = substr($0, 1, 1)
      if (quote == "\"" || quote == "\047") {
        $0 = substr($0, 2)
        end = index($0, quote)
        $0 = end ? substr($0, 1, end - 1) : ""
      } else {
        sub(/^#.*/, "")
        sub(/[ \t]+#.*/, "")
        sub(/[ \t]+$/, "")
        if ($0 == "null" || $0 == "~") $0 = ""
      }
      print
      exit
    }' <"$1" 2>/dev/null
}

# The rule of kubectl: KUBECONFIG is a list, empty names are ignored, and the first
# file that sets current-context wins. Without KUBECONFIG it is ~/.kube/config.
kube_context() {
  local list=$1 directory=$2 file context
  local -a files
  [[ -n $list ]] || list=${HOME-}/.kube/config
  IFS=: read -r -d '' -a files < <(printf '%s\0' "$list")
  for file in "${files[@]}"; do
    [[ -n $file ]] || continue
    [[ $file == /* ]] || file=$directory/$file
    [[ -f $file && -r $file ]] || continue
    context=$(read_context "$file")
    if [[ -n $context ]]; then
      printf '%s' "$context"
      return
    fi
  done
}

lower() {
  # bash 3, the default of macOS, cannot do it alone
  if ((BASH_VERSINFO[0] >= 4)); then
    printf '%s' "${1,,}"
  else
    printf '%s' "$1" | tr '[:upper:]' '[:lower:]'
  fi
}

# True if a part of the name $1 is one of the words $2. Everything but a letter separates
# words (prod2), and "non", "pre" and "not" before a word negate it. The same rule as in
# the prompts of this repository; a subshell, because letters depend on the locale.
is_production() (
  { LC_ALL=$locale; } 2>/dev/null
  name=" $(lower "$1") "
  words="$(lower "${2:-$production_words}") "
  while [[ $words == *[[:space:],\|]* ]]; do
    word=${words%%[[:space:],\|]*}
    words=${words#*[[:space:],\|]}
    [[ -n $word ]] || continue
    rest=$name
    while [[ $rest == *[![:alpha:]]"$word"[![:alpha:]]* ]]; do
      before=${rest%%[![:alpha:]]"$word"[![:alpha:]]*}
      rest=${rest#"$before"?"$word"}
      before=${before%"${before##*[[:alpha:]]}"}
      case " $before" in
        *[![:alpha:]]non | *[![:alpha:]]pre | *[![:alpha:]]not) ;;
        *) return 0 ;;
      esac
    done
  done
  return 1
)

# The first value that is set: the pane option, the session and the global environment
kubeconfig_of_pane() {
  local value line
  value=$(tmux show-options -pqv -t "$1" @kubeconfig 2>/dev/null)
  if [[ -n $value ]]; then
    printf '%s' "$value"
    return
  fi
  line=$(tmux show-environment -t "$1" KUBECONFIG 2>/dev/null) ||
    line=$(tmux show-environment -g KUBECONFIG 2>/dev/null)
  [[ $line == KUBECONFIG=* ]] && printf '%s' "${line#KUBECONFIG=}"
}

main() {
  local pane=${1-} directory branch list context name symbol=''
  [[ $pane =~ ^%[0-9]+$ ]] || return 0
  directory=$(tmux display-message -p -t "$pane" '#{pane_current_path}' 2>/dev/null)

  if [[ -n $directory ]]; then
    branch=$(git_branch "$directory")
    if [[ -n $branch ]]; then
      [[ $(tmux show-options -gqv @kubenoir_powerline 2>/dev/null) == 1 ]] && symbol=$'\xee\x82\xa0 '
      printf '#[fg=#36d399,bg=#121820,nobold] %s%s ' "$symbol" "$(clean "$branch")"
    fi
  fi

  list=$(kubeconfig_of_pane "$pane")
  context=$(kube_context "$list" "$directory")
  context=${context:0:512}
  # A chosen file without a context, or one that cannot be read
  [[ -n $context || -z $list || $list == "${HOME-}/.kube/config" ]] || context='?'
  if [[ -n $context ]]; then
    # EKS names a context by its ARN; the name of the cluster is enough here
    name=$context
    [[ $name == arn:*:cluster/?* ]] && name=${name##*:cluster/}
    name=$(hide_account "$name")
    if is_production "$context" "$(tmux show-options -gqv @kubenoir_production 2>/dev/null)"; then
      printf '#[fg=#031310,bg=#ff5c5c,bold] ! k8s %s #[nobold]' "$(clean "$name")"
    else
      printf '#[fg=#8fbbe8,bg=#121820,nobold] k8s %s ' "$(clean "$name")"
    fi
  fi
  printf '\n'
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
