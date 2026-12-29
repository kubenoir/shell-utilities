#!/usr/bin/env bash
# Checks konsole/, tmux/ and themes/: syntax, colours, contrast, and that hostile
# names cannot run commands or change colours in the status line of tmux.
# Usage: tests/themes.sh
# Needs bash, git and python3. Checks of a missing tool are skipped with a message;
# STRICT=1 turns these skips into failures.
# SPDX-License-Identifier: MIT
set -uo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) || exit 1
work=$(mktemp -d) || exit 1
cd "$work" || exit 1
failed=0
skipped=0

# Nothing here may read or write the real settings of the user
export HOME=$work/home
export XDG_CONFIG_HOME=$HOME/.config XDG_CACHE_HOME=$HOME/.cache XDG_DATA_HOME=$HOME/.local/share
export BAT_CONFIG_DIR=$XDG_CONFIG_HOME/bat GIT_CONFIG_NOSYSTEM=1 LC_ALL=C.UTF-8 TERM=xterm-256color
unset KUBECONFIG TMUX TMUX_PANE FZF_DEFAULT_OPTS FZF_DEFAULT_OPTS_FILE BAT_THEME BAT_CONFIG_PATH NO_COLOR \
  GIT_DIR GIT_WORK_TREE GIT_CONFIG_GLOBAL
mkdir -p "$HOME"

socket=$work/tmux.sock
outer=$work/outer.sock
cleanup() {
  if command -v tmux >/dev/null; then
    tmux -S "$outer" kill-server 2>/dev/null
    tmux -S "$socket" kill-server 2>/dev/null
  fi
  rm -rf "$work"
}
trap cleanup EXIT

ok() { printf 'ok    %s\n' "$1"; }
fail() {
  printf 'FAIL  %s\n' "$1"
  failed=$((failed + 1))
}
skip() {
  printf 'skip  %s\n' "$1"
  skipped=$((skipped + 1))
}
# check DESCRIPTION COMMAND...: passes if the command succeeds
check() {
  local description=$1 output
  shift
  if output=$("$@" 2>&1); then
    ok "$description"
  else
    fail "$description"
    [[ -z $output ]] || printf '%s\n' "$output" | sed 's/^/      /'
  fi
}
equal() { # DESCRIPTION EXPECTED ACTUAL
  if [[ $2 == "$3" ]]; then ok "$1"; else fail "$1: expected '$2', got '$3'"; fi
}

for tool in git python3; do
  command -v "$tool" >/dev/null || {
    echo "FAIL  $tool is required"
    exit 1
  }
done

echo '== Files'
if command -v shellcheck >/dev/null; then
  check 'shellcheck' shellcheck "$root/tmux/kubenoir-status.sh" "$root/tmux/pane-kubeconfig.sh" \
    "$root/themes/fzf/kubenoir.sh" "$root/tests/themes.sh"
else
  skip 'shellcheck is not installed'
fi
check 'the status script is executable' test -x "$root/tmux/kubenoir-status.sh"
check 'syntax, palette and contrast' python3 -I "$root/tests/themes_colours.py" "$root"

echo '== Git'
for file in kubenoir delta; do
  check "$file.gitconfig is valid" git config --file "$root/themes/git/$file.gitconfig" --list
done
bad=
while read -r key; do
  git config --file "$root/themes/git/kubenoir.gitconfig" --get-color "$key" >/dev/null 2>&1 || bad+=" $key"
done < <(git config --file "$root/themes/git/kubenoir.gitconfig" --list --name-only)
equal 'every colour is valid for git' '' "$bad"
repo=$work/repo
git init -q -b main "$repo"
printf 'one\n' >"$repo/file"
git -C "$repo" add file
git -C "$repo" config include.path "$root/themes/git/kubenoir.gitconfig"
printf 'two\n' >"$repo/file"
git -C "$repo" -c color.ui=always --no-pager diff >"$work/diff"
check 'git diff uses the colours' grep -q '48;2;14;39;34m+' "$work/diff"

echo '== fzf'
# shellcheck disable=SC2016 # the inner shell expands these
twice='FZF_DEFAULT_OPTS=--height=40%; . "$1"; first=$FZF_DEFAULT_OPTS; . "$1"
  case $first in "--height=40% --color="*) [ "$first" = "$FZF_DEFAULT_OPTS" ];; *) false;; esac'
for shell in bash zsh; do
  if command -v "$shell" >/dev/null; then
    check "$shell: keeps existing options and appends once" "$shell" -c "$twice" "$shell" "$root/themes/fzf/kubenoir.sh"
  else
    skip "$shell is not installed"
  fi
done
if command -v fzf >/dev/null; then
  # shellcheck disable=SC2016
  check 'fzf accepts the options' bash -c '. "$1"; echo item | fzf --filter=item' bash "$root/themes/fzf/kubenoir.sh"
else
  skip 'fzf is not installed'
fi

echo '== bat, delta, lazygit'
bat=$(command -v bat || command -v batcat)
if [[ -n $bat ]]; then
  mkdir -p "$BAT_CONFIG_DIR/themes"
  cp "$root/themes/bat/kubenoir.tmTheme" "$BAT_CONFIG_DIR/themes/"
  check 'bat builds its cache' "$bat" cache --build
  COLORTERM=truecolor "$bat" --theme=kubenoir --color=always --paging=never -l yaml <<<'key: value' >"$work/bat" 2>&1
  check 'bat uses the theme' grep -q '38;2;54;211;153mkey' "$work/bat"
else
  skip 'bat is not installed'
fi
if command -v delta >/dev/null && [[ -n $bat ]]; then
  git -C "$repo" --no-pager diff --no-color >"$work/plain"
  git config --file "$HOME/.gitconfig" include.path "$root/themes/git/delta.gitconfig"
  delta --features=kubenoir --true-color=always --paging=never <"$work/plain" >"$work/delta" 2>&1
  check 'delta uses the feature' grep -q '48;2;14;39;34m' "$work/delta"
  rm "$HOME/.gitconfig"
else
  skip 'delta (with bat) is not installed'
fi
if command -v lazygit >/dev/null && command -v tmux >/dev/null; then
  tmux -S "$outer" -f /dev/null new-session -d -s lazygit -x 100 -y 30 -c "$repo" \
    "COLORTERM=truecolor lazygit --use-config-file='$root/themes/lazygit/kubenoir.yml'"
  tmux -S "$outer" set -s terminal-features[90] 'xterm-256color:RGB'
  for _ in {1..50}; do
    tmux -S "$outer" capture-pane -p -e -t lazygit >"$work/lazygit"
    grep -Eq '38[;:]2[;:]+92[;:]107[;:]124m' "$work/lazygit" && break
    sleep 0.2
  done
  tmux -S "$outer" kill-session -t lazygit
  check 'lazygit uses the theme' grep -Eq '38[;:]2[;:]+92[;:]107[;:]124m' "$work/lazygit"
else
  skip 'lazygit (with tmux) is not installed'
fi

echo '== Status script'
functions() { # run a function of the script in a clean shell
  # shellcheck disable=SC2016
  timeout 10 bash -c '. "$1"; shift; "$@"' bash "$root/tmux/kubenoir-status.sh" "$@"
}
while IFS='|' read -r answer words name; do
  [[ -n $answer && $answer != '#'* && $name != name ]] || continue
  if functions is_production "$name" "$words"; then result=yes; else result=no; fi
  equal "production: '$name' with '$words'" "$answer" "$result"
  # The answer must not depend on the locale of the tmux server
  if LC_ALL=C functions is_production "$name" "$words"; then result=yes; else result=no; fi
  equal "production: '$name' with '$words', locale C" "$answer" "$result"
done <"$root/tests/production_names.txt"
equal 'account IDs are hidden' '***-a-***/1234567890123' \
  "$(functions hide_account 000000000000-a-000000000000/1234567890123)"
equal 'long names keep their end' 'aaaaaaaaaaaaaa...aaaaaaaaaaa-dev' \
  "$(functions clean aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa-dev)"

kube=$work/kube
mkdir -p "$kube" "$HOME/.kube"
printf 'apiVersion: v1\nkind: Config\n' >"$kube/none"
printf 'current-context: ""\n' >"$kube/empty"
printf 'contexts:\n- name: x\n  current-context: nested\nusers:\n- user: {token: MARKER}\ncurrent-context: first # note\n' >"$kube/first"
printf 'current-context: "second"\n' >"$kube/second"
printf 'current-context: home\n' >"$HOME/.kube/config"
equal 'kubeconfig: default file' home "$(functions kube_context '' /)"
equal 'kubeconfig: first file that sets the context wins' first \
  "$(functions kube_context ":$kube/missing:$kube/none:$kube/empty::$kube/first:$kube/second" /)"
equal 'kubeconfig: quoted value, relative path' second "$(functions kube_context second "$kube")"
equal 'kubeconfig: no context, no output' '' "$(functions kube_context "$kube/none" /)"
printf '"current-context": key\n' >"$kube/key"
equal 'kubeconfig: quoted key' key "$(functions kube_context "$kube/key" /)"
mkfifo "$kube/pipe"
equal 'kubeconfig: pipes are not opened' second "$(functions kube_context "$kube/pipe:$kube/second" /)"

if command -v timeout >/dev/null; then
  for file in HEAD included; do
    git init -q -b main "$work/pipe-$file"
    git -C "$work/pipe-$file" config include.path included
    rm -f "$work/pipe-$file/.git/$file"
    mkfifo "$work/pipe-$file/.git/$file"
    SECONDS=0
    functions git_branch "$work/pipe-$file" >/dev/null
    check "a pipe as .git/$file does not block" test "$SECONDS" -lt 8
  done
fi

echo '== tmux'
if ! command -v tmux >/dev/null; then
  skip 'tmux is not installed'
else
  inner() { tmux -S "$socket" "$@"; }

  # The configuration in a directory with a space and a quote
  config=$work/"it's config"
  mkdir -p "$config"
  cp "$root/tmux/"{tmux.conf,kubenoir.conf,kubenoir-status.sh} "$config/"

  # A second, plain tmux is the terminal: it draws the status line of the first one
  export KUBECONFIG=$kube/tmux
  printf 'current-context: demo-prod\n' >"$KUBECONFIG"
  inner -f "$config/tmux.conf" new-session -d -s demo -x 150 -y 12 -c "$repo" 'exec sleep 600'
  check 'the configuration loads without errors' inner source-file "$config/tmux.conf"
  env -u KUBECONFIG tmux -S "$outer" -f /dev/null new-session -d -x 150 -y 12 \
    "tmux -S '$socket' attach; sleep 600"
  inner set -g status-interval 1

  screen() { tmux -S "$outer" capture-pane -p -e | tail -n 1; }
  plain() { tmux -S "$outer" capture-pane -p | tail -n 1; }
  # Wait until the status line contains a text
  shows() {
    local _
    for _ in {1..60}; do
      [[ $(plain) == *"$1"* ]] && return
      sleep 0.2
    done
    echo "status line: $(plain)"
    return 1
  }

  equal 'escape-time' 10 "$(inner show -sv escape-time)"
  equal 'the prefix is the default one' C-b "$(inner show -gv prefix)"
  equal 'windows start at 1' 1 "$(inner display-message -p '#{window_index}')"
  check 'the status line shows the branch' shows ' main '
  check 'the status line shows the context' shows '! k8s demo-prod'
  # The outer tmux may write the colour as 24-bit or as the nearest of 256
  red() { [[ $(screen) =~ 48[\;:]2[\;:]+255[\;:]92[\;:]92|48[\;:]5[\;:]203 ]]; }
  check 'production is red' red
  not_red() { ! red; }
  not_red_soon() {
    local _
    for _ in {1..60}; do
      not_red && return
      sleep 0.2
    done
    return 1
  }
  inner set -g @kubenoir_production 'main'
  check 'the list of production words is an option' not_red_soon
  inner set -gu @kubenoir_production
  printf 'current-context: demo-nonprod\n' >"$KUBECONFIG"
  check 'the context follows the file' shows ' k8s demo-nonprod'
  check 'non-production is not red' not_red
  inner set-option -p -t demo @kubeconfig "$kube/second"
  check 'the pane option has priority' shows ' k8s second'
  inner set-option -pu -t demo @kubeconfig
  inner set-environment -t demo KUBECONFIG "$kube/first"
  check 'the session environment comes next' shows ' k8s first'
  inner set-environment -u -t demo KUBECONFIG
  # Only the name of the cluster is shown, but the whole context decides
  inner set -g @kubenoir_production '000000000000'
  printf 'current-context: arn:aws:eks:eu-west-1:000000000000:cluster/shop\n' >"$KUBECONFIG"
  check 'an account ID can mean production' shows '! k8s shop'
  inner set -gu @kubenoir_production
  printf 'current-context: ""\n' >"$KUBECONFIG"
  check 'a chosen file without a context is shown' shows ' k8s ? '

  for shell in bash zsh; do
    command -v "$shell" >/dev/null || continue
    options=(--norc)
    [[ $shell == bash ]] || options=(-f)
    inner respawn-pane -k -t demo env "KUBECONFIG=$kube/none" "$shell" "${options[@]}" -i
    inner send-keys -t demo -l ". '$root/tmux/pane-kubeconfig.sh'; export KUBECONFIG=$kube/second"
    inner send-keys -t demo Enter
    check "$shell: the pane reports its own KUBECONFIG" shows ' k8s second'
    # A nested shell reports its own file; after it the first one must be shown again
    inner send-keys -t demo -l "KUBECONFIG=$kube/first $shell ${options[*]} -i"
    inner send-keys -t demo Enter
    inner send-keys -t demo -l ". '$root/tmux/pane-kubeconfig.sh'"
    inner send-keys -t demo Enter
    check "$shell: a nested shell reports its KUBECONFIG" shows ' k8s first'
    inner send-keys -t demo -l exit
    inner send-keys -t demo Enter
    check "$shell: the outer shell reports it again" shows ' k8s second'
    inner send-keys -t demo -l "(exit 3)"
    inner send-keys -t demo Enter
    inner send-keys -t demo -l "echo \"code=\$?\" >'$work/code.$shell'"
    inner send-keys -t demo Enter
    for _ in {1..50}; do
      [[ -s $work/code.$shell ]] && break
      sleep 0.2
    done
    equal "$shell: the exit code is kept" 'code=3' "$(cat "$work/code.$shell")"
    inner set-option -pu -t demo @kubeconfig
  done
  inner respawn-pane -k -t demo -c "$repo" 'exec sleep 600'

  # Everything below tries to create this file, or to turn something red
  bait=$work/bait
  unhurt() {
    if [[ -e $bait ]]; then
      echo 'a command was run'
      return 1
    fi
    if red; then
      echo "the style was changed: $(screen)"
      return 1
    fi
  }

  hostile_branches=(
    "#(touch\${IFS}$bait)" "\$(touch\${IFS}$bait)" "\`touch\${IFS}$bait\`" "';touch\${IFS}$bait;'"
    '#{E:@evil}' '#{@evil}' '#[bg=#ff5c5c]' '##[bg=#ff5c5c]' '#,}#[bg=#ff5c5c]' '%H%M' "a'\"b"
    $'bidi-\u202eabc'
  )
  inner set -g @evil "#(touch $bait)#[bg=#ff5c5c]"
  git -C "$repo" config core.fsmonitor "touch $bait"
  git -C "$repo" config core.hooksPath "$work"
  git -C "$repo" config alias.symbolic-ref "!touch $bait"
  number=0
  for branch in "${hostile_branches[@]}"; do
    # Written directly, because git itself refuses some of these names
    number=$((number + 1))
    printf 'ref: refs/heads/n%s/%s\n' "$number" "$branch" >"$repo/.git/HEAD"
    if git -C "$repo" symbolic-ref HEAD >/dev/null 2>&1; then
      check "hostile branch is shown: $branch" shows " n$number/"
    fi
    sleep 1.2
    check "hostile branch is harmless: $branch" unhurt
  done
  printf 'ref: refs/heads/main\n' >"$repo/.git/HEAD"

  number=0
  for context in "${hostile_branches[@]}" "x #(touch $bait)" $'\e[41mred\a'; do
    number=$((number + 1))
    printf 'current-context: n%s/%s\n' "$number" "$context" >"$KUBECONFIG"
    check "hostile context is shown: $(printf '%q' "$context")" shows " k8s n$number/"
    sleep 1.2
    check 'hostile context is harmless' unhurt
  done
  printf 'current-context: demo\n' >"$KUBECONFIG"

  # The bait has slashes, so directories, which cannot, use a relative name
  number=0
  for directory in '#(touch bait)' "\$(touch bait)" "\`touch bait\`" "';touch bait;'" '";touch bait;"' \
    '#{E:@evil}' '#[bg=#ff5c5c]' $'new\nline' '-C' '%H' '#{q:x}'; do
    number=$((number + 1))
    path=$work/dirs/$directory
    mkdir -p "$path"
    git init -q -b "dir$number" "$path"
    # Not with -c, because tmux expands formats in the argument of -c
    # shellcheck disable=SC2016
    inner respawn-pane -k -t demo bash -c 'cd -- "$1" && exec sleep 600' bash "$path"
    if [[ $directory != *$'\n'* ]]; then
      check "hostile directory, branch is shown: $directory" shows " dir$number "
    fi
    # The split keys must open the same directory
    tmux -S "$outer" send-keys C-b '"'
    sleep 1.2
    if [[ $directory != *$'\n'* ]]; then
      equal 'the split keeps the directory' "$path" "$(inner display-message -p '#{pane_current_path}')"
    fi
    inner kill-pane -a
    check 'hostile directory is harmless' unhurt
  done
  found=$(find "$work" -name bait)
  equal 'no hostile directory name was run' '' "$found"

  for name in "#(touch $bait)" '#[bg=#ff5c5c]' '##[bg=#ff5c5c]' '#{E:@evil}' '%H' '#,}#[bg=#ff5c5c]' \
    'aaaaaaaaaaaaaaaaaaaaaa#[bg=#ff5c5c]' 'aaaaaaaaaaaaaaaaaaaaaaa#[bg=#ff5c5c]' '#######################[bg=#ff5c5c]'; do
    # The rename commands expand formats themselves, once, so the name comes from an option
    inner set -g @name "$name"
    inner rename-window -t demo '#{@name}'
    inner rename-session '#{@name}'
    equal 'the name is set' "$name" "$(inner display-message -p '#{window_name}')"
    sleep 1.2
    check "hostile window and session name: $name" unhurt
    inner rename-session demo
  done
fi

printf '\n%s failed, %s skipped\n' "$failed" "$skipped"
if [[ ${STRICT-} == 1 && $skipped -gt 0 ]]; then
  exit 1
fi
((failed == 0))
