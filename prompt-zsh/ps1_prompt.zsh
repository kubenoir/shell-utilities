# Powerline-style prompt for zsh, the counterpart of prompt-bash.
# One file for every user: root is detected and gets the red host segment.
# Names from outside (directory, Git branch, environments) are never evaluated, see _kubenoir_literal.

# Appends a segment to $line: background, foreground, text.
# Uses $line, $last_bg, $arrow and $thin_arrow of the caller.
_kubenoir_segment() {
  if [[ $last_bg == "$1" ]]; then
    line+=$thin_arrow
  elif [[ -n $last_bg ]]; then
    line+="%K{$1}%F{$last_bg}$arrow"
  else
    line+="%K{$1}"
  fi
  line+="%F{$2}$3"
  last_bg=$1
}

# Makes a string safe for PROMPT. Puts the result into REPLY; $1 is the text, $2 names a global variable.
# With PROMPT_SUBST the shell expands PROMPT, so PROMPT gets only a reference to that variable:
# the value itself is not expanded again. Uses $subst and $bang of the caller.
_kubenoir_literal() {
  REPLY=${(V)1}
  REPLY=${REPLY//\%/%%}
  (( bang )) && REPLY=${REPLY//\!/!!}
  if (( subst )); then
    typeset -g "$2=$REPLY"
    REPLY="\${$2}"
  fi
}

# Puts the first line of a file into REPLY.
_kubenoir_first_line() {
  REPLY=
  [[ -r $1 ]] && IFS= read -r REPLY < "$1"
  [[ -n $REPLY ]]
}

# Sets $branch, $modified, $staged and $conflicts of the caller; fails outside of a repository.
# The text of $branch is what __git_ps1 prints by default.
_kubenoir_git() {
  (( $+commands[git] )) || return 1

  local REPLY dir ref= label= state= step= total= both
  local -a info lines
  info=("${(@f)$(command git rev-parse --git-dir --is-inside-git-dir --is-bare-repository \
    --is-inside-work-tree 2>/dev/null)}")
  (( $#info >= 4 )) || return 1
  dir=${(F)info[1,-4]}

  if [[ $info[-1] == true ]]; then
    lines=("${(@f)$(command git --no-optional-locks status --porcelain=v2 --branch \
      --no-ahead-behind --untracked-files=no 2>/dev/null)}")
    ref=${${(M)lines:#\# branch.head *}#\# branch.head }
    [[ $ref == '(detached)' ]] && ref=
    # A submodule with nothing but untracked files (S..U) is not modified for git diff either
    modified=${#${(M)${lines:#[12] ?? S..U *}:#[12] ?M *}}
    # git diff also lists a conflicted file as modified if both sides have it
    both=${#${(M)lines:#u (UU|AA) *}}
    (( modified += both ))
    staged=${#${(M)lines:#[12] [AM]? *}}
    conflicts=${#${(M)lines:#u *}}
  else
    ref=$(command git symbolic-ref HEAD 2>/dev/null)
    ref=${ref#refs/heads/}
  fi

  # Operation in progress
  if [[ -d $dir/rebase-merge ]]; then
    state='|REBASE'
    _kubenoir_first_line "$dir/rebase-merge/head-name" && label=${REPLY#refs/heads/}
    _kubenoir_first_line "$dir/rebase-merge/msgnum" && step=$REPLY
    _kubenoir_first_line "$dir/rebase-merge/end" && total=$REPLY
  elif [[ -d $dir/rebase-apply ]]; then
    _kubenoir_first_line "$dir/rebase-apply/next" && step=$REPLY
    _kubenoir_first_line "$dir/rebase-apply/last" && total=$REPLY
    if [[ -f $dir/rebase-apply/rebasing ]]; then
      state='|REBASE'
      _kubenoir_first_line "$dir/rebase-apply/head-name" && label=${REPLY#refs/heads/}
    elif [[ -f $dir/rebase-apply/applying ]]; then
      state='|AM'
    else
      state='|AM/REBASE'
    fi
  elif [[ -f $dir/MERGE_HEAD ]]; then
    state='|MERGING'
  elif [[ -f $dir/CHERRY_PICK_HEAD ]]; then
    state='|CHERRY-PICKING'
  elif [[ -f $dir/REVERT_HEAD ]]; then
    state='|REVERTING'
  elif _kubenoir_first_line "$dir/sequencer/todo"; then
    case $REPLY in
      (p[[:blank:]]*|pick[[:blank:]]*) state='|CHERRY-PICKING' ;;
      (revert[[:blank:]]*) state='|REVERTING' ;;
    esac
  elif [[ -f $dir/BISECT_LOG ]]; then
    state='|BISECTING'
  fi
  [[ -n $step && -n $total ]] && state+=" $step/$total"

  if [[ -f $dir/info/sparse-checkout &&
        $(command git config --bool core.sparseCheckout 2>/dev/null) == true ]]; then
    state="|SPARSE$state"
  fi

  if [[ $info[-3] == true && $info[-2] != true ]]; then
    label='GIT_DIR!'
  elif [[ -z $label ]]; then
    label=$ref
    if [[ -z $label ]]; then
      # Detached HEAD: the tag of the commit, or its abbreviated hash
      label=$(command git describe --tags --exact-match HEAD 2>/dev/null) ||
        label="$(command git rev-parse --short HEAD 2>/dev/null)..."
      label="($label)"
    fi
    [[ $info[-3] == true ]] && label="BARE:$label"
  fi

  branch=$label$state
}

# Environment indicators: AWS profile, Kubernetes context and Terraform workspace.
# They are optional: without them the prompt is the same as before.
# Names from outside are never evaluated: unusual characters are replaced, and what remains
# goes through _kubenoir_literal.
#
# Settings, read before every prompt:
#   KUBENOIR_PROMPT_ENV=0        hide all indicators
#   KUBENOIR_PROMPT_AWS=0        hide the AWS profile
#   KUBENOIR_PROMPT_KUBE=0|1     never / always show the Kubernetes context; by default it is
#                                shown if it is production or if KUBECONFIG is set
#   KUBENOIR_PROMPT_TF=0         hide the Terraform workspace
#   KUBENOIR_PROMPT_PROD="..."   words that mean production, default: prod production prd live

# Makes a harmless, printable string of $1. Puts the result into REPLY.
_kubenoir_clean() {
  local rest
  REPLY=${1:0:512}
  # Colour and cursor sequences
  while [[ $REPLY == *$'\e['* ]]; do
    rest=${REPLY#*$'\e['}
    rest=${rest#"${rest%%[[:alpha:]]*}"}
    REPLY=${REPLY%%$'\e['*}${rest#?}
  done
  REPLY=${REPLY//[[:cntrl:]]/}
  REPLY=${REPLY//[^[:alnum:] ._:\/@+=,-]/?}
}

# Succeeds if the name $1 contains a production word as a separate word part.
# A digit also separates words (prod1); "non", "pre" and "not" before the word negate it.
_kubenoir_is_production() {
  local name=" ${(L)1} " rest before word words
  words=${KUBENOIR_PROMPT_PROD:-prod production prd live}
  words="${(L)words} "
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
}

# Puts the current context of kubectl into REPLY, without starting kubectl.
# Like kubectl, uses the first file of KUBECONFIG that sets it. No other line is kept.
_kubenoir_kube_context() {
  setopt local_options no_xtrace # the file contains credentials, do not trace them
  local files=${KUBECONFIG:-${HOME-}/.kube/config}: file
  local -a lines
  REPLY=
  while [[ -z $REPLY && $files == *:* ]]; do
    file=${files%%:*}
    files=${files#*:}
    # Only a regular file, reading a pipe could block the prompt
    [[ -f $file && -r $file ]] || continue
    lines=(${(M)${(f)mapfile[$file]}:#current-context:*})
    REPLY=${${lines[1]-}#current-context:}
    REPLY=${REPLY#"${REPLY%%[![:space:]]*}"}
    case $REPLY in
      \"*) REPLY=${REPLY#\"} REPLY=${REPLY%%\"*} ;;
      \'*) REPLY=${REPLY#\'} REPLY=${REPLY%%\'*} ;;
      \#*) REPLY= ;;
      *) REPLY=${REPLY%%[[:space:]]#*} REPLY=${REPLY%"${REPLY##*[![:space:]]}"} ;;
    esac
    [[ $REPLY != null && $REPLY != '~' ]] || REPLY=
  done
}

# Puts the Terraform or OpenTofu workspace into REPLY, nothing for the default one.
_kubenoir_terraform_workspace() {
  local file=${TF_DATA_DIR:-.terraform}/environment
  REPLY=${TF_WORKSPACE-}
  if [[ -z $REPLY && -f $file && -r $file ]]; then
    IFS= read -r REPLY 2>/dev/null < "$file" || :
    REPLY=${REPLY#"${REPLY%%[![:space:]]*}"}
    REPLY=${REPLY%"${REPLY##*[![:space:]]}"}
  fi
  [[ $REPLY != default ]] || REPLY=
}

# Appends an indicator to the prompt: label, name, variable for _kubenoir_literal.
# With "production" as the 4th argument other environments are not shown.
_kubenoir_indicator() {
  local REPLY bg=236 fg=158
  [[ -n $2 ]] || return 0
  _kubenoir_clean "$2"
  # Amazon EKS: the name of the cluster is enough, without the account ID
  [[ $REPLY != arn:*:cluster/?* ]] || REPLY=${REPLY##*:cluster/}
  if _kubenoir_is_production "$REPLY"; then
    bg=203 fg=16
  elif [[ ${4-} == production ]]; then
    return 0
  fi
  (( $#REPLY <= 32 )) || REPLY="${REPLY:0:14}...${REPLY: -15}"
  _kubenoir_literal "${REPLY:-?}" $3
  _kubenoir_segment $bg $fg " $1:$REPLY "
}

_kubenoir_environment() {
  local REPLY kube=
  [[ ${KUBENOIR_PROMPT_ENV-} != 0 ]] || return 0

  if [[ ${KUBENOIR_PROMPT_AWS-} != 0 ]]; then
    _kubenoir_indicator aws "${AWS_VAULT:-${AWS_PROFILE:-${AWS_DEFAULT_PROFILE-}}}" _kubenoir_aws
  fi
  if [[ ${KUBENOIR_PROMPT_KUBE-} != 0 ]]; then
    [[ ${KUBENOIR_PROMPT_KUBE-} == 1 || -n ${KUBECONFIG-} ]] || kube=production
    _kubenoir_kube_context
    _kubenoir_indicator k8s "$REPLY" _kubenoir_kube "$kube"
  fi
  if [[ ${KUBENOIR_PROMPT_TF-} != 0 ]]; then
    _kubenoir_terraform_workspace
    _kubenoir_indicator tf "$REPLY" _kubenoir_terraform
  fi
}

_kubenoir_precmd() {
  local code=$? # must stay the first command
  local subst=0 bang=0
  # Only here, because emulate resets the options of the user for this function
  [[ -o promptsubst ]] && subst=1
  [[ -o promptbang ]] && bang=1
  emulate -L zsh

  # Powerline symbols from the private use area, as UTF-8 bytes: U+E0B0, U+E0B1, U+E0A2, U+E0A0
  local arrow=$'\xee\x82\xb0' thin_arrow=$'\xee\x82\xb1' lock=$'\xee\x82\xa2' branch_sign=$'\xee\x82\xa0'
  local line= last_bg= REPLY dir host_bg=22 staged_fg=22
  local branch= modified=0 staged=0 conflicts=0
  local -a running

  if (( EUID == 0 )); then
    host_bg=1 staged_fg=1
  fi

  if [[ $PWD == "${HOME-}" ]]; then
    dir='~'
  else
    dir=${PWD:t}
    _kubenoir_literal "${dir:-/}" _kubenoir_dir
    dir=$REPLY
  fi

  _kubenoir_segment 234 250 ' %D{%H:%M:%S} '
  _kubenoir_segment $host_bg 255 ' @%m '
  _kubenoir_environment
  _kubenoir_segment 24 255 " $dir "
  [[ -w $PWD ]] || _kubenoir_segment 160 255 " $lock "

  running=(${(M)${(v)jobstates}:#running:*})
  (( $#running )) && _kubenoir_segment 93 255 " ⏎$#running "

  if _kubenoir_git; then
    _kubenoir_literal "$branch" _kubenoir_branch
    _kubenoir_segment 234 255 " $branch_sign ($REPLY) "
    _kubenoir_segment 255 24 " ✚$modified "
    line+="%F{234}$thin_arrow%F{$staged_fg} ✔$staged "
    line+="%F{234}$thin_arrow%F{9} ✘$conflicts "
  fi

  if (( code == 0 )); then
    _kubenoir_segment 234 255 ' $ '
  else
    _kubenoir_segment 160 255 " \$ ⚑ $code "
  fi

  PROMPT="$line%k%F{$last_bg}$arrow%f "
}

# The Linux text console has neither the colours nor the symbols
if [[ ${TERM-} != linux ]]; then
  zmodload zsh/parameter zsh/mapfile
  autoload -Uz add-zsh-hook
  add-zsh-hook precmd _kubenoir_precmd
fi
