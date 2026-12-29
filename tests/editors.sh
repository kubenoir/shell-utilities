#!/usr/bin/env bash
# Starts Vim and Neovim with the configurations of this repository, without plugins and network:
# there must be no error, the colour scheme must load and every .vim and .lua file must parse.
# Usage: tests/editors.sh [--plugins] [vim|nvim]...
#   --plugins   also runs :IdeInstall in both editors and starts them with the plugins (downloads them from GitHub)
# Needs Vim 9.1 or newer, Neovim 0.12 or newer, and git. VIM_PROGRAM and NVIM_PROGRAM select other programs.
# SPDX-License-Identifier: MIT
set -uo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) || exit 1
plugins=0
editors=()
for argument in "$@"; do
  case $argument in
    --plugins) plugins=1 ;;
    vim | nvim) editors+=("$argument") ;;
    *) sed -n '4,5s/^# //p' "$0" >&2; exit 2 ;;
  esac
done
(( ${#editors[@]} > 0 )) || editors=(vim nvim)

vim=$(command -v "${VIM_PROGRAM:-vim}")
nvim=$(command -v "${NVIM_PROGRAM:-nvim}")
for editor in "${editors[@]}"; do
  [[ -n ${!editor} ]] || { echo "Missing program: $editor" >&2; exit 2; }
done

work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/home/.config" "$work/files" "$work/run"
cp -RL "$root/nvim" "$work/home/.config/nvim"
cp -RL "$root/vim" "$work/home/.vim"
printf 'locals {\n  name = "demo"\n}\n' >"$work/files/main.tf"
printf 'key: value\n' >"$work/files/values.yaml"
printf '#!/bin/sh\necho demo\n' >"$work/files/run.sh"
printf 'print("demo")\n' >"$work/files/app.py"

passed=0
failed=0
result() { # description, output of the check: empty if it passed
  if [[ -z $2 ]]; then
    passed=$((passed + 1))
    printf 'ok    %s\n' "$1"
  else
    failed=$((failed + 1))
    printf 'FAIL  %s\n' "$1"
    sed "s|$work/home/.config/nvim|nvim|g; s|$work/home/.vim|vim|g; s/^/      /" <<<"$2"
  fi
}

# Runs a program in a clean environment. A dead proxy blocks the network, unless it is needed.
isolated() {
  local -a network=(https_proxy=http://127.0.0.1:9 http_proxy=http://127.0.0.1:9 GIT_ALLOW_PROTOCOL=file)
  # An error at the start of Vim waits for a key, which never comes
  local seconds=20
  [[ ${online-} != 1 ]] || { network=(); seconds=300; }
  (cd "$work/files" && timeout --kill-after=5 "$seconds" env -i PATH="$PATH" HOME="$work/home" TERM=xterm-256color COLORTERM=truecolor \
    LC_ALL=C.UTF-8 XDG_RUNTIME_DIR="$work/run" GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 \
    "${network[@]}" REPORT="$work/report" "$@")
}

# Vim needs an input that stays open, otherwise it exits before the timers run
mkfifo "$work/input"
exec 3<>"$work/input"

# Opens the sample files, waits for the timers and writes the problems, or nothing, to $REPORT
cat >"$work/start.vim" <<'END'
function! Report(...) abort
  let l:problems = []
  let l:messages = split(execute('messages'), "\n")
  let l:hint = 'Plugins are not installed. Run :IdeInstall'
  for l:line in l:messages
    if l:line =~# '\v^(Error|E\d+:|line +\d+:|stack traceback)|\.lua:\d+:|Vim(\(\w+\))?:E\d+'
      let l:problems += [l:line]
    endif
  endfor
  if get(g:, 'colors_name', '') !=# 'kubenoir'
    let l:problems += ['colour scheme: ' . get(g:, 'colors_name', 'none')]
  endif
  if !exists(':IdeInstall')
    let l:problems += [':IdeInstall is missing']
  endif
  if (match(l:messages, l:hint) >= 0) != ($EXPECT_HINT ==# '1')
    let l:problems += ['the hint about missing plugins is ' . ($EXPECT_HINT ==# '1' ? 'missing' : 'shown')] + l:messages
  endif
  for [l:name, l:type] in items({'main.tf': 'terraform', 'values.yaml': 'yaml', 'run.sh': 'sh', 'app.py': 'python'})
    if getbufvar(l:name, '&filetype') !=# l:type
      let l:problems += [l:name . ' has the file type "' . getbufvar(l:name, '&filetype') . '"']
    endif
  endfor
  call writefile(l:problems + ['done'], $REPORT)
  qall!
endfunction
autocmd VimEnter * call timer_start(1000, 'Report')
END

started() { # description, 1 if the hint about missing plugins is expected, command...
  local description=$1 hint=$2 output code problems
  shift 2
  rm -f "$work/report"
  output=$(isolated EXPECT_HINT="$hint" "$@" <&3 2>&1)
  code=$?
  if [[ $(tail -n 1 "$work/report" 2>/dev/null) == "done" ]]; then
    problems=$(sed '$d' "$work/report")
    [[ $code == 0 || -n $problems ]] || problems="exit code $code"
  else
    problems="the editor did not finish, exit code $code"$'\n'$(tail -c 2000 <<<"$output" | tr -cd '[:print:]\n')
  fi
  result "$description" "$problems"
}
samples=(main.tf values.yaml run.sh app.py)

test_vim() {
  local -a start=("$vim" --not-a-term -i NONE -c "source $work/start.vim" -c 'silent argdo edit' "${samples[@]}")
  echo "== $("$vim" --version | head -n 1)"
  # shellcheck disable=SC2016 # Vim expands it
  result 'Vim is 9.1 or newer, with +vim9script' \
    "$(isolated "$vim" --not-a-term -es -u NONE -i NONE \
      -c 'if v:version < 901 || !has("vim9script") | call writefile(["too old or too small"], "/dev/stdout") | endif' -c 'qall!' <&3 2>&1)"
  started 'Vim starts without plugins' 1 "${start[@]}"
  (( plugins )) || return 0
  online=1 isolated "$vim" --not-a-term -i NONE -c 'IdeInstall' -c 'qall!' <&3 >"$work/install" 2>&1
  started 'Vim installs its plugins and starts with them' 0 "${start[@]}"
}

# Prints the files with syntax errors. The Vim parser is part of Neovim; Vim itself notices an
# error in a function only when the function runs.
cat >"$work/parse.lua" <<'END'
local function find_error(node)
  if node:type() == 'ERROR' or node:missing() then
    return node
  end
  for child in node:iter_children() do
    local found = child:has_error() and find_error(child) or child:missing() and child
    if found then
      return found
    end
  end
end
local count = 0
for _, path in ipairs(arg) do
  count = count + 1
  if path:match('%.lua$') then
    local _, err = loadfile(path)
    if err then
      print(err)
    end
  else
    local text = table.concat(vim.fn.readfile(path), '\n') .. '\n'
    local tree = vim.treesitter.get_string_parser(text, 'vim'):parse()[1]:root()
    if tree:has_error() then
      print(('%s:%d: syntax error'):format(path, (find_error(tree) or tree):start() + 1))
    end
  end
end
if count == 0 then
  print('no files')
end
END

test_nvim() {
  local -a files start=("$nvim" --headless -i NONE -c "source $work/start.vim" -c 'silent argdo edit' "${samples[@]}")
  echo "== $("$nvim" --version | head -n 1)"
  result 'Neovim is 0.12 or newer' \
    "$(isolated "$nvim" --clean --headless -c 'if !has("nvim-0.12") | echo "too old" | endif' -c 'qall!' 2>&1)"
  mapfile -t files < <(find "$work/home/.config/nvim" "$work/home/.vim" "$root/vim-common" \
    -type f \( -name '*.lua' -o -name '*.vim' -o -name vimrc \) | sort)
  result "${#files[@]} .lua and .vim files parse" \
    "$(isolated "$nvim" --clean --headless -l "$work/parse.lua" "${files[@]}" 2>&1)"
  started 'Neovim starts without plugins' 1 "${start[@]}"
  (( plugins )) || return 0
  online=1 isolated "$nvim" --headless -i NONE -c 'IdeInstall' -c 'qall!' >"$work/install" 2>&1
  result 'the lock file is unchanged' \
    "$(diff "$root/nvim/nvim-pack-lock.json" "$work/home/.config/nvim/nvim-pack-lock.json" 2>&1)"
  started 'Neovim installs its plugins and starts with them' 0 "${start[@]}"
}

for editor in "${editors[@]}"; do
  "test_$editor"
done
printf '\n%d passed, %d failed\n' "$passed" "$failed"
(( failed == 0 ))
