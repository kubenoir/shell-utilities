#!/usr/bin/env bash
# Tests of prompt-bash and prompt-zsh. Needs bash 4.4 or newer, zsh and git.
# Uses only a temporary directory: the home directory and the settings of the user are not read.
# Usage: tests/prompt.sh [prompt-bash/user/ps1_prompt prompt-bash/root/ps1_prompt prompt-zsh/ps1_prompt.zsh]

set -Eeuo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
user_file=${1:-$repo/prompt-bash/user/ps1_prompt}
root_file=${2:-$repo/prompt-bash/root/ps1_prompt}
zsh_file=${3:-$repo/prompt-zsh/ps1_prompt.zsh}

for program in zsh git; do
  command -v "$program" > /dev/null || { echo "Missing program: $program" >&2; exit 2; }
done

tmp=$(mktemp -d)
finished=
trap 'rm -rf "$tmp"; [[ -n $finished ]] || echo "Stopped before the end" >&2' EXIT
mkdir -p "$tmp/home/.kube" "$tmp/work" "$tmp/repo"
canary=$tmp/canary
kube=$tmp/kubeconfig

passed=0
failed=0
shells=(user root zsh zsh-subst)

pass() { passed=$((passed + 1)); }
fail() {
  failed=$((failed + 1))
  printf 'FAIL: %s\n' "$1"
  shift
  (( $# == 0 )) || printf '      %.300q\n' "$@"
}
equal() { # name, expected, actual
  if [[ $2 == "$3" ]]; then pass; else fail "$1" "$2" "$3"; fi
}
contains() {
  if [[ $3 == *"$2"* ]]; then pass; else fail "$1: missing" "$2" "$3"; fi
}
lacks() {
  if [[ $3 != *"$2"* ]]; then pass; else fail "$1: must not contain" "$2" "$3"; fi
}

# Shell code that runs in the tested shell: loads the prompt, leaves the wanted exit code, prints the prompt.
# shellcheck disable=SC2016
bash_driver='
  if [[ -r ${GIT_PROMPT_FILE-} ]]; then
    source "$GIT_PROMPT_FILE"
  else
    __git_ps1() { local b; b=$(git symbolic-ref --short HEAD 2>/dev/null) && printf " (%s)" "$b"; }
  fi
  source "$1"
  (exit "$2")
  ps1_powerline
  printf "%s" "${PS1@P}"'
# shellcheck disable=SC2016
zsh_driver='
  [[ $3 == zsh-subst ]] && setopt prompt_subst
  source "$1"
  (exit $2)
  _kubenoir_precmd
  print -nrP -- "$PROMPT"'

# Prints the expanded prompt: render <shell> <exit code> [NAME=value]...
# A prompt that waits for a pipe or reads without end is stopped, and has no text.
render() {
  local shell=$1 code=$2
  shift 2
  local -a run
  case $shell in
    user) run=(bash --norc --noprofile -c "$bash_driver" bash "$user_file") ;;
    root) run=(bash --norc --noprofile -c "$bash_driver" bash "$root_file") ;;
    zsh*) run=(zsh -f -c "$zsh_driver" zsh "$zsh_file") ;;
  esac
  timeout 10 env -i PATH="$PATH" HOME="$tmp/home" TERM=xterm-256color LC_ALL=C.UTF-8 \
    GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 "$@" "${run[@]}" "$code" "$shell" 2>&1 ||
    printf '[the shell failed with %d]' "$?"
}

# Removes the colours and the width markers of bash.
plain() {
  sed -E $'s/\e\\[[0-9;]*m//g; s/[\001\002]//g'
}

# The indicators only: what stands between the host and the directory "work".
indicators() {
  local text
  text=$(render "$@" | plain)
  text=${text#* @}
  text=${text#* }
  text=${text%% work *}
  text=${text//$'\xee\x82\xb0'/>}
  printf '%s' "${text//$'\xee\x82\xb1'/|}"
}

kubeconfig() { # context as YAML, file
  printf 'apiVersion: v1\nclusters: []\ncontexts: []\ncurrent-context: %s\nkind: Config\nusers:\n- name: u\n  user:\n    token: TOPSECRET\n' "$1" > "${2:-$kube}"
}

# Makes the output independent of the time and the machine, and readable.
normalise() {
  sed -E $'s/[\001\002]//g; s/[0-9]{2}:[0-9]{2}:[0-9]{2}/TIME/; s/ @[^ ]+ / @HOST /; s/\e/^/g; s/\xee\x82\xb0/>/g; s/\xee\x82\xb1/|/g; s/\xee\x82\xa0/B/g'
}

red='48;5;203m'
calm='48;5;236m'

cd "$tmp/work"

echo '# The two bash files differ only in the colours of root'
strip_colours() { sed -E 's/;5;(1|22)m/;5;Xm/g; s/ENV_BG=(1|22)$/ENV_BG=X/' "$1"; }
equal 'user and root file' "$(strip_colours "$user_file")" "$(strip_colours "$root_file")"

echo '# Without indicators the prompt looks as before'
git -c init.defaultBranch=main init -q "$tmp/repo"
# Output of the version without indicators: ^ is ESC, > and | are the arrows, B is the branch sign
declare -A golden=(
  ['user work']='^[48;5;234m^[38;5;250m TIME ^[48;5;22m^[38;5;234m>^[48;5;22m^[38;5;255m @HOST ^[48;5;24m^[38;5;22m>^[48;5;24m^[38;5;255m work ^[48;5;234m^[38;5;24m>^[48;5;234m^[38;5;255m $ ^[0m^[38;5;234m>^[0m '
  ['user repo']='^[48;5;234m^[38;5;250m TIME ^[48;5;22m^[38;5;234m>^[48;5;22m^[38;5;255m @HOST ^[48;5;24m^[38;5;22m>^[48;5;24m^[38;5;255m repo ^[48;5;234m^[38;5;24m>^[48;5;234m^[38;5;255m B (main) ^[48;5;255m^[38;5;234m>^[38;5;24m ✚0 ^[38;5;234m|^[38;5;22m ✔0 ^[38;5;234m|^[38;5;9m ✘0 ^[38;5;255m^[48;5;160m>^[48;5;160m^[38;5;255m $ ⚑ 3 ^[0m^[38;5;160m>^[0m '
  ['root work']='^[48;5;234m^[38;5;250m TIME ^[48;5;1m^[38;5;234m>^[48;5;1m^[38;5;255m @HOST ^[48;5;24m^[38;5;1m>^[48;5;24m^[38;5;255m work ^[48;5;234m^[38;5;24m>^[48;5;234m^[38;5;255m $ ^[0m^[38;5;234m>^[0m '
  ['root repo']='^[48;5;234m^[38;5;250m TIME ^[48;5;1m^[38;5;234m>^[48;5;1m^[38;5;255m @HOST ^[48;5;24m^[38;5;1m>^[48;5;24m^[38;5;255m repo ^[48;5;234m^[38;5;24m>^[48;5;234m^[38;5;255m B (main) ^[48;5;255m^[38;5;234m>^[38;5;24m ✚0 ^[38;5;234m|^[38;5;1m ✔0 ^[38;5;234m|^[38;5;9m ✘0 ^[38;5;255m^[48;5;160m>^[48;5;160m^[38;5;255m $ ⚑ 3 ^[0m^[38;5;160m>^[0m '
  ['zsh work']='^[48;5;234m^[38;5;250m TIME ^[48;5;22m^[38;5;234m>^[38;5;255m @HOST ^[48;5;24m^[38;5;22m>^[38;5;255m work ^[48;5;234m^[38;5;24m>^[38;5;255m $ ^[49m^[38;5;234m>^[39m '
  ['zsh repo']='^[48;5;234m^[38;5;250m TIME ^[48;5;22m^[38;5;234m>^[38;5;255m @HOST ^[48;5;24m^[38;5;22m>^[38;5;255m repo ^[48;5;234m^[38;5;24m>^[38;5;255m B (main) ^[48;5;255m^[38;5;234m>^[38;5;24m ✚0 ^[38;5;234m|^[38;5;22m ✔0 ^[38;5;234m|^[91m ✘0 ^[48;5;160m^[38;5;255m>^[38;5;255m $ ⚑ 3 ^[49m^[38;5;160m>^[39m '
)
for shell in "${shells[@]}"; do
  cd "$tmp/work"
  equal "$shell: plain directory" "${golden[${shell%-subst} work]}" "$(render "$shell" 0 | normalise)"
  cd "$tmp/repo"
  equal "$shell: repository, exit code" "${golden[${shell%-subst} repo]}" "$(render "$shell" 3 | normalise)"
done
cd "$tmp/work"

echo '# Sources and settings'
kubeconfig dev-cluster
kubeconfig home-prod "$tmp/home/.kube/config"
for shell in "${shells[@]}"; do
  export_home=(KUBENOIR_PROMPT_KUBE=0)
  equal "$shell: AWS_PROFILE" '> aws:dev >' "$(indicators "$shell" 0 "${export_home[@]}" AWS_PROFILE=dev AWS_DEFAULT_PROFILE=other)"
  equal "$shell: AWS_DEFAULT_PROFILE" '> aws:other >' "$(indicators "$shell" 0 "${export_home[@]}" AWS_DEFAULT_PROFILE=other)"
  equal "$shell: production in a variable that is not active" '> aws:dev > AWS_DEFAULT_PROFILE:acme-prod >' \
    "$(indicators "$shell" 0 "${export_home[@]}" AWS_PROFILE=dev AWS_DEFAULT_PROFILE=acme-prod)"
  contains "$shell: production in a variable that is not active is red" "$red" \
    "$(render "$shell" 0 "${export_home[@]}" AWS_VAULT=dev AWS_PROFILE=prod)"
  equal "$shell: the same production profile twice" '> aws:prod >' \
    "$(indicators "$shell" 0 "${export_home[@]}" AWS_VAULT=prod AWS_PROFILE=prod)"
  equal "$shell: AWS_VAULT" '> aws:vault >' "$(indicators "$shell" 0 "${export_home[@]}" AWS_VAULT=vault AWS_PROFILE=dev)"
  equal "$shell: all" '> aws:dev | k8s:dev-cluster | tf:stage >' \
    "$(indicators "$shell" 0 AWS_PROFILE=dev KUBECONFIG="$kube" TF_WORKSPACE=stage)"
  equal "$shell: production between others" '> aws:dev > k8s:home-prod > tf:stage >' \
    "$(indicators "$shell" 0 AWS_PROFILE=dev TF_WORKSPACE=stage)"
  equal "$shell: all off" '>' \
    "$(indicators "$shell" 0 KUBENOIR_PROMPT_ENV=0 AWS_PROFILE=dev KUBECONFIG="$kube" TF_WORKSPACE=stage)"
  equal "$shell: AWS off" '> k8s:dev-cluster | tf:stage >' \
    "$(indicators "$shell" 0 KUBENOIR_PROMPT_AWS=0 AWS_PROFILE=dev KUBECONFIG="$kube" TF_WORKSPACE=stage)"
  equal "$shell: Kubernetes off" '> aws:dev | tf:stage >' \
    "$(indicators "$shell" 0 KUBENOIR_PROMPT_KUBE=0 AWS_PROFILE=dev KUBECONFIG="$kube" TF_WORKSPACE=stage)"
  equal "$shell: Terraform off" '> aws:dev | k8s:dev-cluster >' \
    "$(indicators "$shell" 0 KUBENOIR_PROMPT_TF=0 AWS_PROFILE=dev KUBECONFIG="$kube" TF_WORKSPACE=stage)"
  contains "$shell: exit code" ' $ ⚑ 42 ' "$(render "$shell" 42 AWS_PROFILE=prod | plain)"
done

echo '# Kubernetes context'
for shell in user zsh; do
  # A context that is not production is hidden, unless KUBECONFIG or the setting asks for it
  kubeconfig dev-cluster "$tmp/home/.kube/config"
  equal "$shell: default file, not production" '>' "$(indicators "$shell" 0)"
  equal "$shell: default file, always" '> k8s:dev-cluster >' "$(indicators "$shell" 0 KUBENOIR_PROMPT_KUBE=1)"
  equal "$shell: empty KUBECONFIG" '> k8s:dev-cluster >' "$(indicators "$shell" 0 KUBENOIR_PROMPT_KUBE=1 KUBECONFIG=)"
  equal "$shell: empty list" '> k8s:? >' "$(indicators "$shell" 0 KUBENOIR_PROMPT_KUBE=1 KUBECONFIG=:)"

  kubeconfig '""' "$tmp/empty"
  kubeconfig one "$tmp/one"
  kubeconfig two "$tmp/two words"
  printf 'kind: Config\n' > "$tmp/unset"
  mkfifo "$tmp/pipe" 2>/dev/null || :
  equal "$shell: first file that sets it" '> k8s:one >' \
    "$(indicators "$shell" 0 KUBECONFIG="$tmp/pipe::$tmp/missing:$tmp:$tmp/unset:$tmp/empty:$tmp/one:$tmp/two words")"
  equal "$shell: file with a space" '> k8s:two >' "$(indicators "$shell" 0 KUBECONFIG="$tmp/two words:$tmp/one")"

  while IFS='#' read -r yaml expected; do
    kubeconfig "${yaml//HASH/#}"
    equal "$shell: YAML $yaml" "$expected" "$(indicators "$shell" 0 KUBECONFIG="$kube")"
  done << 'END'
"quoted"  HASH comment#> k8s:quoted >
'single'#> k8s:single >
name HASH comment#> k8s:name >
aHASHb#> k8s:a?b >
null#> k8s:? >
HASH only a comment#> k8s:? >
arn:aws:eks:<REGION>:<ACCOUNT_ID>:cluster/shop#> k8s:shop >
END
  equal "$shell: missing file" '> k8s:? >' "$(indicators "$shell" 0 KUBECONFIG="$tmp/missing")"
  for key in '"current-context"' "'current-context'"; do
    printf '%s: name\n' "$key" > "$kube"
    equal "$shell: key $key" '> k8s:name >' "$(indicators "$shell" 0 KUBECONFIG="$kube")"
  done
  # The colour belongs to the whole name, also if only a part of it is shown
  kubeconfig arn:aws:eks:eu-west-1:000000000000:cluster/shop
  output=$(render "$shell" 0 KUBECONFIG="$kube" KUBENOIR_PROMPT_PROD=000000000000)
  contains "$shell: account ID as a production word" "$red" "$output"
  contains "$shell: account ID as a production word, short name" ' k8s:shop ' "$(plain <<< "$output")"
  kubeconfig 000000000000-a-000000000000/1234567890123
  equal "$shell: account IDs are hidden" '> k8s:***-a-***/1234567890123 >' "$(indicators "$shell" 0 KUBECONFIG="$kube")"
  printf 'current-context: crlf\r\n' > "$kube"
  equal "$shell: CRLF" '> k8s:crlf >' "$(indicators "$shell" 0 KUBECONFIG="$kube")"
  printf 'current-context: last' > "$kube"
  equal "$shell: no newline at the end" '> k8s:last >' "$(indicators "$shell" 0 KUBECONFIG="$kube")"
  kubeconfig prod
  lacks "$shell: no other content" TOPSECRET "$(render "$shell" 0 KUBECONFIG="$kube")"
done
# A traced shell must not print the credentials either
printf 'users:\n- user:\n    token: TOPSECRET\ncurrent-context: prod\n' > "$kube"
for case in "bash $user_file ps1_powerline" "zsh $zsh_file _kubenoir_precmd"; do
  read -r shell file command <<< "$case"
  output=$(env -i PATH="$PATH" HOME="$tmp/home" TERM=xterm-256color LC_ALL=C.UTF-8 KUBECONFIG="$kube" \
    "$shell" -c "__git_ps1() { :; }; source \"\$1\"; set -x; $command; echo traced" "$shell" "$file" 2>&1)
  lacks "$shell: xtrace" TOPSECRET "$output"
  contains "$shell: xtrace stays on" '+' "${output##*k8s}"
done
kubeconfig dev-cluster "$tmp/home/.kube/config"

echo '# Terraform workspace'
mkdir -p .terraform "$tmp/data"
for shell in user zsh; do
  printf 'stage' > .terraform/environment
  equal "$shell: environment file" '> tf:stage >' "$(indicators "$shell" 0)"
  equal "$shell: TF_WORKSPACE wins" '> tf:qa >' "$(indicators "$shell" 0 TF_WORKSPACE=qa)"
  equal "$shell: TF_WORKSPACE=default" '>' "$(indicators "$shell" 0 TF_WORKSPACE=default)"
  printf 'data\n' > "$tmp/data/environment"
  equal "$shell: TF_DATA_DIR" '> tf:data >' "$(indicators "$shell" 0 TF_DATA_DIR="$tmp/data")"
  equal "$shell: missing TF_DATA_DIR" '>' "$(indicators "$shell" 0 TF_DATA_DIR="$tmp/none")"
  printf 'default' > .terraform/environment
  equal "$shell: default" '>' "$(indicators "$shell" 0)"
  printf '\n \t\nprod\n\n' > .terraform/environment
  equal "$shell: white space around the name" '> tf:prod >' "$(indicators "$shell" 0)"
  printf 'prod\nx' > .terraform/environment
  contains "$shell: a line break separates words" "$red" "$(render "$shell" 0)"
  head -c 5000000 /dev/zero | tr '\0' x > .terraform/environment
  equal "$shell: huge file" '> tf:xxxxxxxxxxxxxx...xxxxxxxxxxxxxxx >' "$(indicators "$shell" 0)"
  printf 'TOPSECRET\n' > "$tmp/secret"
  for target in "$tmp/secret" /dev/zero "$tmp/pipe"; do
    ln -sf "$target" .terraform/environment
    equal "$shell: link to $target" '>' "$(indicators "$shell" 0)"
  done
  rm .terraform/environment
  mkfifo .terraform/environment
  equal "$shell: pipe" '>' "$(indicators "$shell" 0)"
  rm -r .terraform
  ln -s "$tmp/data" .terraform
  equal "$shell: linked directory" '> tf:data >' "$(indicators "$shell" 0)"
  rm .terraform
  mkdir .terraform
done
rm -r .terraform

echo '# Production detection'
for shell in user zsh; do
  while IFS='|' read -r answer words name; do
    [[ -n $answer && $answer != '#'* && $name != name ]] || continue
    output=$(render "$shell" 0 AWS_PROFILE="$name" KUBENOIR_PROMPT_PROD="$words")
    if [[ $answer == yes ]]; then
      contains "$shell: '$name' is production with '$words'" "$red" "$output"
    else
      contains "$shell: '$name' is not production with '$words'" "$calm" "$output"
    fi
  done < "$repo/tests/production_names.txt"
  for name in prod PROD production prd live acme-prod prod-eu acme_prod_1 prod1 a.prd.b team/live x@Production \
    eu-west-1-prod01 reprod-prod non-prod-prod; do
    contains "$shell: $name is production" "$red" "$(render "$shell" 0 AWS_PROFILE="$name")"
  done
  for name in dev nonprod non-prod non_prod NON-PROD preprod pre-prod pre.prod not-prod product products \
    reproduction deliver alive olive prods non--prod 'non prod'; do
    output=$(render "$shell" 0 AWS_PROFILE="$name")
    contains "$shell: $name is shown" "$calm" "$output"
    lacks "$shell: $name is not production" "$red" "$output"
  done
  contains "$shell: own word" "$red" "$(render "$shell" 0 KUBENOIR_PROMPT_PROD='éles, blue42' AWS_PROFILE=acme-ÉLES)"
  contains "$shell: own word with digits" "$red" "$(render "$shell" 0 KUBENOIR_PROMPT_PROD='éles, blue42' AWS_PROFILE=x-blue42)"
  lacks "$shell: own words replace the default" "$red" "$(render "$shell" 0 KUBENOIR_PROMPT_PROD=main AWS_PROFILE=prod)"
  lacks "$shell: own words are not patterns" "$red" "$(render "$shell" 0 KUBENOIR_PROMPT_PROD='* [a-z]*' AWS_PROFILE=dev)"
done

echo '# Hostile names'
long=$(printf 'x%.0s' {1..5000})
# shellcheck disable=SC1003,SC2016
hostile=(
  '$(touch '"$canary"')'
  '`touch '"$canary"'`'
  '${x:=$(touch '"$canary"')}'
  '$_ps1_aws$PWD'
  '%F{red}%{%}%n%$(touch '"$canary"')'
  '%(?.%{.%})'
  'a\[\e[31m\]\u\w\\'
  '!!!1'
  $'a\e[31mb\e]0;title\ac'
  $'\e[2J\e[H\e['
  $'\e\e[m[31mx'
  $'a\nb\tc\rd'
  $'\001\002\177\b'
  $'\xc2\x9b31m\xe2\x80\xae\xff\xfe'
  "'\"; touch $canary; \""
  "$long"
)
check_hostile() { # name of the test, rendered prompt
  local text
  text=$(plain <<< "$2")
  if LC_ALL=C grep -q $'[\001-\037\177]' <<< "$text" || LC_ALL=C grep -q $'\xc2[\x80-\x9f]' <<< "$text"; then
    fail "$1: control characters" "$text"
  else
    pass
  fi
  if [[ -e $canary ]]; then
    fail "$1: a command was executed"
    rm -f "$canary"
  else
    pass
  fi
}
mkdir .terraform
for shell in "${shells[@]}"; do
  for name in "${hostile[@]}"; do
    output=$(render "$shell" 0 AWS_PROFILE="$name")
    check_hostile "$shell: AWS $name" "$output"
    contains "$shell: AWS $name is shown" aws: "$output"
    if (( $(indicators "$shell" 0 KUBENOIR_PROMPT_TF=0 AWS_PROFILE="$name" | wc -m) > 40 )); then
      fail "$shell: too long" "$name"
    else
      pass
    fi
    kubeconfig "$name"
    check_hostile "$shell: Kubernetes $name" "$(render "$shell" 0 KUBECONFIG="$kube")"
    printf '%s' "$name" > .terraform/environment
    check_hostile "$shell: Terraform $name" "$(render "$shell" 0)"
  done
done
rm -r .terraform
for shell in "${shells[@]}"; do
  # shellcheck disable=SC2016
  for name in '$(touch canary)' '`touch canary`' '%F{red}%n' 'a\u\w'; do
    mkdir -p "$tmp/dirs/$name"
    cd "$tmp/dirs/$name"
    output=$(render "$shell" 0 AWS_PROFILE=prod | plain)
    contains "$shell: directory $name" " $name " "$output"
    if [[ -e canary ]]; then fail "$shell: directory $name was executed"; else pass; fi
  done
done
cd "$tmp/work"

echo '# Truncation keeps both ends and the colour'
for shell in user zsh; do
  name=gke_some-long-project-name_europe-west3-a_production-cluster-blue
  equal "$shell: long name" '> aws:gke_some-long-...on-cluster-blue >' "$(indicators "$shell" 0 AWS_PROFILE="$name")"
  contains "$shell: long name colour" "$red" "$(render "$shell" 0 AWS_PROFILE="$name")"
done

echo '# Git: the numbers are those of git diff'
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
new_repo() { # name: a repository with a few committed files, becomes the current directory
  git init -q "$tmp/git/$1"
  cd "$tmp/git/$1"
  git symbolic-ref HEAD refs/heads/main
  for file in a b c d e f; do printf '%s\n' "$file" 1 2 3 4 5 > "$file"; done
  git add .
  git commit -qm first
}
numbers() { # the numbers that a shell shows, with the same arguments as render
  local text
  text=$(render "$@" | plain)
  if [[ $text =~ ✚([0-9?]+).*✔([0-9?]+).*✘([0-9?]+) ]]; then
    printf '%s ' "${BASH_REMATCH[@]:1}"
  else
    printf 'no numbers: %s' "$text"
  fi
}
diff_numbers() {
  printf '%d %d %d ' "$(git diff --name-only --diff-filter=M | wc -l)" \
    "$(git diff --staged --name-only --diff-filter=AM | wc -l)" "$(git diff --name-only --diff-filter=U | wc -l)"
}
new_repo changes
echo x >> a; echo x >> b; git add b; echo y >> b; git mv c moved; rm d; git rm -q e; rm f; ln -s a f
echo new > new; git add new; echo untracked > untracked
equal 'the test has every kind of change' '2 2 0 ' "$(diff_numbers)"
new_repo conflicts
git checkout -q -b other
echo o > a; git rm -q b; echo o > c; echo o > new; git mv d d1; git add .; git commit -qm other
git checkout -q main
echo m > a; echo m > b; git rm -q c; echo m > new; git mv d d2; git add .; git commit -qm main
git merge other > /dev/null 2>&1 || :
equal 'the test has every kind of conflict' 7 "$(git diff --name-only --diff-filter=U | wc -l)"
for shell in "${shells[@]}"; do
  for name in changes conflicts; do
    cd "$tmp/git/$name"
    expected=$(diff_numbers)
    equal "$shell: $name" "$expected" "$(numbers "$shell" 0)"
    equal "$shell: $name, not looking for modified files" "? ${expected#* }" \
      "$(numbers "$shell" 0 KUBENOIR_PROMPT_GIT_STATE=0)"
  done
done

echo '# Git: no program of a repository is started'
program="touch $canary"
mkdir "$tmp/hooks"
printf '#!/bin/sh\n%s\n' "$program" > "$tmp/hooks/post-index-change"
chmod +x "$tmp/hooks/post-index-change"
filtered() { # name, git config arguments: a repository where "a" has the same size but another time
  new_repo "$1"
  shift
  echo 'a filter=x' > .git/info/attributes
  git config "$@"
  touch -d '2001-01-01' a
}
new_repo monitor
git config core.fsmonitor "$program; false"
echo x >> a
new_repo hook
git config core.hooksPath "$tmp/hooks"
touch -d '2001-01-01' a
filtered clean filter.x.clean "$program; cat"
filtered process filter.x.process "$program; false"
filtered include include.path ../filter
git config --file .git/../filter filter.x.clean "$program; cat"
filtered worktree extensions.worktreeConfig true
git config --worktree filter.x.clean "$program; cat"
filtered invalid-byte filter.x.required false
printf '[filter "\xff"]\n\tclean = "%s; cat"\n' "$program" >> .git/config
printf 'a filter=\xff\n' > .git/info/attributes
filtered uppercase filter.X.Clean.clean "$program; cat"
echo 'a filter=X.Clean' > .git/info/attributes
filtered conditional 'includeIf.onbranch:main.path' ../filter
cp "$tmp/git/include/filter" filter
filtered lfs lfs.extension.x.clean "$program; cat"
new_repo missing-object
git config core.repositoryFormatVersion 1
git config extensions.partialClone origin
git config remote.origin.promisor true
git config remote.origin.url ssh://localhost/none
git config core.sshCommand "$program;"
tree=$(git rev-parse 'HEAD^{tree}')
rm -f ".git/objects/${tree:0:2}/${tree:2}"
new_repo submodule
(new_repo submodule/inner)
git add inner 2> /dev/null
git commit -qm inner
git -C inner config core.fsmonitor "$program; false"
git -C inner config filter.x.clean "$program; cat"
echo 'a filter=x' > inner/.git/info/attributes
touch -d '2001-01-01' inner/a
# A directory in a cloned repository that looks like a repository itself
git init -q --bare "$tmp/git/outer/docs"
cd "$tmp/git/outer/docs"
git symbolic-ref HEAD refs/heads/main
git config core.bare false
git config core.worktree .
echo x > a
git add a
git config core.fsmonitor "$program; false"
echo 'a filter=x' > info/attributes
git config filter.x.clean "$program; cat"
touch -d '2001-01-01' a

git_prompt=
for file in /usr/lib/git-core/git-sh-prompt /usr/share/git-core/contrib/completion/git-prompt.sh; do
  [[ ! -r $file ]] || git_prompt=$file
done
[[ -n $git_prompt ]] || echo 'skip: __git_ps1 of Git was not found, a simple replacement is tested'
dirty=(GIT_PROMPT_FILE="$git_prompt" GIT_PS1_SHOWDIRTYSTATE=1 GIT_PS1_SHOWUNTRACKEDFILES=1 GIT_PS1_SHOWUPSTREAM=auto)
safe() { # name, expected numbers, shell, more variables
  local output
  rm -f "$canary"
  output=$(numbers "$3" 0 "${@:4}")
  equal "$1: numbers" "$2" "$output"
  if [[ -e $canary ]]; then fail "$1: a program was started"; else pass; fi
}
# The tests are worth something only if Git does start these programs
for name in monitor hook clean process include conditional worktree invalid-byte uppercase missing-object submodule outer/docs; do
  cp -a "$tmp/git/$name" "$tmp/copy"
  rm -f "$canary"
  (cd "$tmp/copy" && git diff --name-only > /dev/null 2>&1; git status > /dev/null 2>&1) || :
  if [[ -e $canary ]]; then pass; else fail "$name: the test does not start a program"; fi
  rm -rf "$tmp/copy"
done
for shell in "${shells[@]}"; do
  while read -r name expected; do
    cd "$tmp/git/$name"
    safe "$shell: $name" "$expected " "$shell"
    [[ $shell == zsh* ]] || safe "$shell: $name, with GIT_PS1_SHOWDIRTYSTATE" "$expected " "$shell" "${dirty[@]}"
  done << 'END'
monitor 1 0 0
hook 0 0 0
clean ? 0 0
process ? 0 0
include ? 0 0
conditional ? 0 0
worktree ? 0 0
invalid-byte ? 0 0
uppercase ? 0 0
lfs ? 0 0
missing-object ? ? ?
submodule 0 0 0
outer/docs ? ? ?
END
  # The filters of the user are used, those of the repository only on request
  cd "$tmp/git/hook"
  echo 'a filter=x' > .git/info/attributes
  git config --file "$tmp/gitconfig" filter.x.clean "$program; cat"
  rm -f "$canary"
  equal "$shell: filter of the user" '0 0 0 ' "$(numbers "$shell" 0 GIT_CONFIG_GLOBAL="$tmp/gitconfig")"
  if [[ -e $canary ]]; then pass; else fail "$shell: the filter of the user was not used"; fi
  cd "$tmp/git/clean"
  rm -f "$canary"
  equal "$shell: trusted filter" '0 0 0 ' "$(numbers "$shell" 0 KUBENOIR_PROMPT_GIT_STATE=1)"
  if [[ -e $canary ]]; then pass; else fail "$shell: the trusted filter was not used"; fi
  rm -f "$canary"
done
# Git before 2.26 does not know --show-scope
mkdir "$tmp/old"
cat > "$tmp/old/git" << END
#!/bin/sh
case " \$* " in *' --show-scope '*) exit 129 ;; esac
exec "$(command -v git)" "\$@"
END
chmod +x "$tmp/old/git"
for shell in "${shells[@]}"; do
  cd "$tmp/git/clean"
  safe "$shell: old Git, filter" '? 0 0 ' "$shell" PATH="$tmp/old:$PATH"
  cd "$tmp/git/changes"
  safe "$shell: old Git" '2 2 0 ' "$shell" PATH="$tmp/old:$PATH"
done

echo '# Git: names and state files from a stranger'
new_repo names
mkdir .git/rebase-merge
printf '1\n' > .git/rebase-merge/msgnum
printf '2\n' > .git/rebase-merge/end
directory=$tmp/dirs/$'d\e]0;x\a\xc2\x9by\xe2\x80\xae\x9b'
mkdir -p "$directory"
for shell in "${shells[@]}"; do
  for locale in C.UTF-8 C; do
    cd "$tmp/git/names"
    rm -f .git/rebase-merge/head-name
    printf 'refs/heads/n\xc2\x9b31m\x9b32m\e[33m\xe2\x80\xae\xe2\x81\xa6\n' > .git/rebase-merge/head-name
    for place in branch directory; do
      [[ $place == branch ]] || cd "$directory"
      output=$(render "$shell" 0 LC_ALL="$locale" GIT_PROMPT_FILE="$git_prompt" | plain)
      check_hostile "$shell: $place, $locale" "$output"
      # U+009B alone or in UTF-8, U+202E and U+2066; no symbol of the prompt contains the byte 9B
      if LC_ALL=C grep -q $'\x9b\\|\xe2\x80\xae\\|\xe2\x81\xa6' <<< "$output"; then
        fail "$shell: $place, $locale: characters that control the terminal" "$output"
      else
        pass
      fi
    done
  done
  [[ $shell == zsh* || -n $git_prompt ]] || continue
  cd "$tmp/git/names"
  contains "$shell: rebase" 'REBASE 1/2' "$(render "$shell" 0 GIT_PROMPT_FILE="$git_prompt" | plain)"
  for target in "$tmp/secret" /dev/zero "$tmp/pipe"; do
    ln -sf "$target" .git/rebase-merge/head-name
    output=$(render "$shell" 0 GIT_PROMPT_FILE="$git_prompt" | plain)
    contains "$shell: state file is a link to $target" 'REBASE 1/2' "$output"
    lacks "$shell: state file is a link to $target" TOPSECRET "$output"
  done
  rm .git/rebase-merge/head-name
  mkfifo .git/rebase-merge/head-name
  contains "$shell: state file is a pipe" 'REBASE 1/2' "$(render "$shell" 0 GIT_PROMPT_FILE="$git_prompt" | plain)"
  rm .git/rebase-merge/head-name
  for file in rebase-merge/onto sequencer/todo BISECT_START CHERRY_PICK_HEAD; do
    mkdir -p .git/sequencer
    echo start > .git/BISECT_LOG
    mkfifo ".git/$file"
    equal "$shell: $file is a pipe" '? 0 0 ' "$(numbers "$shell" 0)"
    rm -r ".git/$file" .git/sequencer .git/BISECT_LOG
  done
  [[ $shell == zsh* ]] || equal "$shell: GIT_PS1_SHOWCOLORHINTS adds no characters" \
    "$(render "$shell" 0 GIT_PROMPT_FILE="$git_prompt" | plain | normalise)" \
    "$(render "$shell" 0 GIT_PROMPT_FILE="$git_prompt" GIT_PS1_SHOWCOLORHINTS=1 | plain | normalise)"
done

echo '# The directory is what \W shows'
mkdir -p "$tmp/dirs/árvíztűrő tükör/b c"
for shell in "${shells[@]}"; do
  while IFS='|' read -r directory home expected; do
    # If the home directory is /, zsh shows it as ~ and bash as /
    [[ $shell$directory$home != zsh*// ]] || expected='~'
    cd "$directory"
    contains "$shell: directory $directory, home $home" " $expected " \
      "$(render "$shell" 0 HOME="$home" PROMPT_DIRTRIM=1 KUBENOIR_PROMPT_ENV=0 | plain)"
  done << END
/|/nowhere|/
/|/|/
/usr|/nowhere|usr
/usr/bin|/usr|bin
$tmp/work|$tmp/work|~
$tmp/dirs/árvíztűrő tükör|$tmp|árvíztűrő tükör
$tmp/dirs/árvíztűrő tükör/b c|$tmp|b c
END
done
cd "$tmp/work"

finished=1
printf '%d passed, %d failed\n' "$passed" "$failed"
(( failed == 0 ))
