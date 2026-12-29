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
  # Marks that change the direction of the text; (V) shows only the control characters
  local marks=$'\xd8\x9c\xe2\x80\x8e\xe2\x80\x8f\xe2\x80\xaa\xe2\x80\xab\xe2\x80\xac\xe2\x80\xad'
  marks+=$'\xe2\x80\xae\xe2\x81\xa6\xe2\x81\xa7\xe2\x81\xa8\xe2\x81\xa9'
  REPLY=${(V)1}
  REPLY=${REPLY//[$marks]/?}
  REPLY=${REPLY//\%/%%}
  (( bang )) && REPLY=${REPLY//\!/!!}
  if (( subst )); then
    typeset -g "$2=$REPLY"
    REPLY="\${$2}"
  fi
}

# Puts the beginning of a file into REPLY, 4096 bytes are more than enough for a name.
# The file may come from a stranger: no links, devices or pipes.
_kubenoir_read() {
  REPLY=
  [[ -f $1 && ! -h $1 && -r $1 ]] && sysread -s 4096 REPLY 2>/dev/null < "$1"
}

# Puts the first line of a file into REPLY.
_kubenoir_first_line() {
  _kubenoir_read "$1"
  REPLY=${REPLY%%$'\n'*}
  [[ -n $REPLY ]]
}

# Git: a repository can name programs in its own configuration, and Git starts them even for
# a harmless question such as "what has changed". The prompt must not run them.
#   KUBENOIR_PROMPT_GIT_STATE=0|1  never look for modified files / always, even if that runs the
#                                  filters of the repository, and also look into submodules

# Git without the programs of the repository: no file system monitor, no hooks,
# and no download of missing objects (the second variable is for Git before 2.45).
# Only for $(...), because it replaces the shell to be faster.
_kubenoir_run_git() {
  export GIT_NO_LAZY_FETCH=1 GIT_ALLOW_PROTOCOL=
  exec git --no-optional-locks -c core.fsmonitor= -c core.hooksPath=/dev/null "$@" 2>/dev/null
}

# Succeeds if looking for modified files would run a filter that the repository itself defines.
# Filters in the settings of the user, such as those of Git LFS, are trusted.
_kubenoir_git_has_filter() {
  local names code keys='^(filter\..*\.(clean|process)|lfs\.extension\..*)$'
  # The C locale, because otherwise a name with an invalid character does not match
  names=$(LC_ALL=C _kubenoir_run_git config --show-scope --name-only --get-regexp $keys)
  code=$?
  if (( code == 129 )); then
    # Git before 2.26 cannot tell where a setting comes from
    [[ -n $(LC_ALL=C _kubenoir_run_git config --name-only --get-regexp $keys) ]]
    return
  fi
  [[ $'\n'$names == *$'\n'(local|worktree)$'\t'* ]]
}

# Prints the branch and the changed files of the Git directory $1, fails if that is not possible or not safe.
# With safe.bareRepository a directory of a cloned repository cannot pretend to be a repository
# with its own settings. This is not git diff, because that rewrites the index, which runs a hook.
_kubenoir_git_status() {
  local file
  local -a options
  case ${KUBENOIR_PROMPT_GIT_STATE-} in
    (0) return 1 ;;
    (1) ;;
    (*) _kubenoir_git_has_filter && return 1
      # Git would run in the submodules too, with their settings
      options=(--ignore-submodules=dirty) ;;
  esac
  # Git reads these to the end, a link to a device or a pipe would block it
  for file in $1/rebase-{merge,apply}/{head-name,onto} $1/{sequencer/todo,BISECT_START,{CHERRY_PICK,REVERT}_HEAD}; do
    [[ ! -h $file && ( ! -e $file || -f $file ) ]] || return 1
  done
  _kubenoir_run_git -c safe.bareRepository=explicit status --porcelain=v2 --branch \
    --no-ahead-behind --untracked-files=no $options
}

# Sets $branch, $modified, $staged and $conflicts of the caller; fails outside of a repository.
# "?" means an unknown number.
# The text of $branch is what __git_ps1 prints by default.
_kubenoir_git() {
  (( $+commands[git] )) || return 1

  local REPLY output dir ref= label= state= step= total= both
  local -a info lines
  info=("${(@f)$(_kubenoir_run_git rev-parse --git-dir --is-inside-git-dir --is-bare-repository \
    --is-inside-work-tree)}")
  (( $#info >= 4 )) || return 1
  dir=${(F)info[1,-4]}

  if [[ $info[-1] == true ]] && output=$(_kubenoir_git_status "$dir"); then
    lines=("${(@f)output}")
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
    ref=$(_kubenoir_run_git symbolic-ref HEAD)
    ref=${ref#refs/heads/}
    if [[ $info[-1] == true ]]; then
      modified='?' staged='?' conflicts='?'
      # This compares only the index with the last commit
      if output=$(_kubenoir_run_git -c safe.bareRepository=explicit diff --cached --no-ext-diff --name-status); then
        lines=("${(@f)output}")
        staged=${#${(M)lines:#[AM]*}}
        conflicts=${#${(M)lines:#U*}}
      fi
    fi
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
        $(_kubenoir_run_git config --bool core.sparseCheckout) == true ]]; then
    state="|SPARSE$state"
  fi

  if [[ $info[-3] == true && $info[-2] != true ]]; then
    label='GIT_DIR!'
  elif [[ -z $label ]]; then
    label=$ref
    if [[ -z $label ]]; then
      # Detached HEAD: the tag of the commit, or its abbreviated hash
      label=$(_kubenoir_run_git describe --tags --exact-match HEAD) ||
        label="$(_kubenoir_run_git rev-parse --short HEAD)..."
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
  REPLY=${REPLY//[[:space:]]/ }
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
    lines=(${(M)${(f)mapfile[$file]}:#(|[\"\'])current-context(|[\"\']):*})
    REPLY=${${lines[1]-}#*:}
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
# Like Terraform, ignores white space around the name. The file must not be a link; the
# directory can be one, because some projects share it that way.
_kubenoir_terraform_workspace() {
  local file=${TF_DATA_DIR:-.terraform}/environment
  REPLY=${TF_WORKSPACE-}
  if [[ -z $REPLY ]]; then
    _kubenoir_read "$file"
    REPLY=${REPLY#"${REPLY%%[![:space:]]*}"}
    REPLY=${REPLY%"${REPLY##*[![:space:]]}"}
  fi
  [[ $REPLY != default ]] || REPLY=
}

# Hides the 12 digits of an AWS account ID in REPLY.
_kubenoir_hide_account() {
  setopt local_options extended_glob
  local match mbegin mend
  while [[ " $REPLY " == (#b)(*[^0-9])[0-9](#c12)([^0-9]*) ]]; do
    REPLY="${match[1]# }***${match[2]% }"
  done
}

# Appends an indicator to the prompt: label, name, variable for _kubenoir_literal.
# With "production" as the 4th argument other environments are not shown.
_kubenoir_indicator() {
  local REPLY bg=236 fg=158
  [[ -n $2 ]] || return 0
  _kubenoir_clean "$2"
  if _kubenoir_is_production "$REPLY"; then
    bg=203 fg=16
  elif [[ ${4-} == production ]]; then
    return 0
  fi
  # Shorter only on the screen. Amazon EKS: the name of the cluster is enough
  [[ $REPLY != arn:*:cluster/?* ]] || REPLY=${REPLY##*:cluster/}
  _kubenoir_hide_account
  (( $#REPLY <= 32 )) || REPLY="${REPLY:0:14}...${REPLY: -15}"
  _kubenoir_literal "${REPLY:-?}" $3
  _kubenoir_segment $bg $fg " $1:$REPLY "
}

_kubenoir_environment() {
  local REPLY kube= name label=aws only= shown=
  [[ ${KUBENOIR_PROMPT_ENV-} != 0 ]] || return 0

  if [[ ${KUBENOIR_PROMPT_AWS-} != 0 ]]; then
    # The first one is the active profile. The others are shown only if they are production,
    # with the name of the variable, because some tools prefer them.
    for name in AWS_VAULT AWS_PROFILE AWS_DEFAULT_PROFILE; do
      [[ -n ${(P)name-} && ${(P)name} != "$shown" ]] || continue
      _kubenoir_indicator "${label:-$name}" "${(P)name}" "_kubenoir_$name" "$only"
      shown=${(P)name} label= only=production
    done
  fi
  if [[ ${KUBENOIR_PROMPT_KUBE-} != 0 ]]; then
    [[ ${KUBENOIR_PROMPT_KUBE-} == 1 || -n ${KUBECONFIG-} ]] || kube=production
    _kubenoir_kube_context
    # A chosen file without a context, or one that cannot be read
    [[ -n $REPLY || -z ${KUBECONFIG-} ]] || REPLY='?'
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
  zmodload zsh/parameter zsh/mapfile zsh/system
  autoload -Uz add-zsh-hook
  add-zsh-hook precmd _kubenoir_precmd
fi
