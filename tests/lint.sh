#!/usr/bin/env bash
# Static checks of every tracked file: shell scripts, JSON, YAML and Python syntax,
# the GitHub workflow, and the relative links and anchors of the Markdown files.
# Usage: tests/lint.sh
# Needs git, zsh, python3 with PyYAML, shellcheck, actionlint and lychee.
# SPDX-License-Identifier: MIT
set -uo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
for program in git zsh python3 shellcheck actionlint lychee; do
  command -v "$program" >/dev/null || { echo "Missing program: $program" >&2; exit 2; }
done

failed=0
check() { # description, command...
  echo "== $1"
  shift
  "$@" || failed=$((failed + 1))
}
# Fills the array "files"; an empty list would silently check nothing
tracked() {
  mapfile -d '' -t files < <(git ls-files -z -- "$@")
  if (( ${#files[@]} == 0 )); then
    echo "No file matches: $*" >&2
    exit 1
  fi
}

third_party=csd-wrapper/wrapper.sh
tracked '*.sh' ":!$third_party"
check 'shellcheck' shellcheck "${files[@]}"
tracked 'prompt-bash/*/ps1_prompt'
check 'shellcheck: bash prompt' shellcheck --shell=bash "${files[@]}"
# Derived from OpenConnect and kept close to the original: unused variables (SC2034), unquoted
# options and paths (SC2086, SC2089, SC2090) and "read" without -r (SC2162) come from there
check 'shellcheck: third-party script' shellcheck --exclude=SC2034,SC2086,SC2089,SC2090,SC2162 "$third_party"
# There is no shellcheck for zsh
tracked '*.zsh' tmux/pane-kubeconfig.sh themes/fzf/kubenoir.sh
for file in "${files[@]}"; do
  check "zsh syntax: $file" zsh -n "$file"
done

parse='
import ast, json, sys
import yaml
failed = False
for path in sys.argv[1:]:
    try:
        with open(path, encoding="utf-8") as file:
            if path.endswith(".json"):
                json.load(file)
            elif path.endswith(".py"):
                ast.parse(file.read(), path)
            else:
                list(yaml.safe_load_all(file))
    except (ValueError, SyntaxError, yaml.YAMLError) as error:
        print(f"{path}: {error}")
        failed = True
sys.exit(failed)'
tracked '*.json' '*.yml' '*.yaml' '*.py'
check 'JSON, YAML and Python syntax' python3 -I -c "$parse" "${files[@]}"

check 'actionlint' actionlint
tracked '*.md'
check 'relative links and anchors' lychee --offline --include-fragments --no-progress "${files[@]}"

echo
if (( failed > 0 )); then
  echo "$failed checks failed"
  exit 1
fi
echo 'All checks passed'
