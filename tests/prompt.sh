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
trap 'rm -rf "$tmp"' EXIT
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
  __git_ps1() { local b; b=$(git symbolic-ref --short HEAD 2>/dev/null) && printf " (%s)" "$b"; }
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
render() {
  local shell=$1 code=$2
  shift 2
  local -a run
  case $shell in
    user) run=(bash --norc --noprofile -c "$bash_driver" bash "$user_file") ;;
    root) run=(bash --norc --noprofile -c "$bash_driver" bash "$root_file") ;;
    zsh*) run=(zsh -f -c "$zsh_driver" zsh "$zsh_file") ;;
  esac
  env -i PATH="$PATH" HOME="$tmp/home" TERM=xterm-256color LC_ALL=C.UTF-8 \
    GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 "$@" "${run[@]}" "$code" "$shell" 2>&1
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
  equal "$shell: empty list" '>' "$(indicators "$shell" 0 KUBENOIR_PROMPT_KUBE=1 KUBECONFIG=:)"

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
null#>
HASH only a comment#>
arn:aws:eks:<REGION>:<ACCOUNT_ID>:cluster/shop#> k8s:shop >
END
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
done
rm -r .terraform

echo '# Production detection'
for shell in user zsh; do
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

printf '%d passed, %d failed\n' "$passed" "$failed"
(( failed == 0 ))
