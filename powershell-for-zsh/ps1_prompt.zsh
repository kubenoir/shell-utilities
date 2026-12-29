# Powerline-style prompt for zsh, the counterpart of powershell-for-bash.
# One file for every user: root is detected and gets the red host segment.
# Names from outside (directory, Git branch) are never evaluated, see _powershell_literal.

# Appends a segment to $line: background, foreground, text.
# Uses $line, $last_bg, $arrow and $thin_arrow of the caller.
_powershell_segment() {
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
_powershell_literal() {
  REPLY=${(V)1}
  REPLY=${REPLY//\%/%%}
  (( bang )) && REPLY=${REPLY//\!/!!}
  if (( subst )); then
    typeset -g "$2=$REPLY"
    REPLY="\${$2}"
  fi
}

# Puts the first line of a file into REPLY.
_powershell_first_line() {
  REPLY=
  [[ -r $1 ]] && IFS= read -r REPLY < "$1"
  [[ -n $REPLY ]]
}

# Sets $branch, $modified, $staged and $conflicts of the caller; fails outside of a repository.
# The text of $branch is what __git_ps1 prints by default.
_powershell_git() {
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
    _powershell_first_line "$dir/rebase-merge/head-name" && label=${REPLY#refs/heads/}
    _powershell_first_line "$dir/rebase-merge/msgnum" && step=$REPLY
    _powershell_first_line "$dir/rebase-merge/end" && total=$REPLY
  elif [[ -d $dir/rebase-apply ]]; then
    _powershell_first_line "$dir/rebase-apply/next" && step=$REPLY
    _powershell_first_line "$dir/rebase-apply/last" && total=$REPLY
    if [[ -f $dir/rebase-apply/rebasing ]]; then
      state='|REBASE'
      _powershell_first_line "$dir/rebase-apply/head-name" && label=${REPLY#refs/heads/}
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
  elif _powershell_first_line "$dir/sequencer/todo"; then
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

_powershell_precmd() {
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
    _powershell_literal "${dir:-/}" _powershell_dir
    dir=$REPLY
  fi

  _powershell_segment 234 250 ' %D{%H:%M:%S} '
  _powershell_segment $host_bg 255 ' @%m '
  _powershell_segment 24 255 " $dir "
  [[ -w $PWD ]] || _powershell_segment 160 255 " $lock "

  running=(${(M)${(v)jobstates}:#running:*})
  (( $#running )) && _powershell_segment 93 255 " ⏎$#running "

  if _powershell_git; then
    _powershell_literal "$branch" _powershell_branch
    _powershell_segment 234 255 " $branch_sign ($REPLY) "
    _powershell_segment 255 24 " ✚$modified "
    line+="%F{234}$thin_arrow%F{$staged_fg} ✔$staged "
    line+="%F{234}$thin_arrow%F{9} ✘$conflicts "
  fi

  if (( code == 0 )); then
    _powershell_segment 234 255 ' $ '
  else
    _powershell_segment 160 255 " \$ ⚑ $code "
  fi

  PROMPT="$line%k%F{$last_bg}$arrow%f "
}

# The Linux text console has neither the colours nor the symbols
if [[ ${TERM-} != linux ]]; then
  zmodload zsh/parameter
  autoload -Uz add-zsh-hook
  add-zsh-hook precmd _powershell_precmd
fi
