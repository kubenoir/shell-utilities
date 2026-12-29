# kubenoir: Vim as a light IDE for DevOps work

The Vim counterpart of the [Neovim configuration](../nvim/): the same colour scheme, file types, keys and protection of secrets, with fewer functions. There is no debugger, no test runner and no key hints, and the highlighting is that of Vim.

![Vim with the file explorer and a Kubernetes manifest with two reported errors](../docs/images/vim-kubernetes.png)

A beginner-friendly guide to installation and the basic commands, in Hungarian: [VIM-NVIM.md](../VIM-NVIM.md).

## Prerequisites

- Vim 9.1 or newer with `+vim9script`. Tested with 9.2 (`vim.gtk3`) on Kali Linux. `vim.tiny` starts too, but with the basic settings only.
- `git`, and `fzf` for the finder. Recommended: `ripgrep`.
- A font with Powerline symbols, for example Hack or Fira Code. Without one add `let g:kubenoir_powerline = 0` to `vimrc`.
- True colour needs `COLORTERM=truecolor`, otherwise 256 colours are used.
- The language servers and linters, see [Tools](#tools).

On Debian or Kali:

```bash
sudo apt install vim-gtk3 git fzf ripgrep shellcheck shfmt npm
```

## Try it without touching your configuration

From the root of the repository:

```bash
vim -u ./vim/vimrc
```

Plugins, undo files and indexes go to `~/.local/share/kubenoir-vim`, never to the configuration. Set `KUBENOIR_VIM_DATA` to use another directory.

## Install

`~/.vimrc` takes precedence over `~/.vim/vimrc`, so move both away if they exist:

```bash
mv ~/.vimrc ~/.vimrc.bak
mv ~/.vim ~/.vim.bak
cp -rL ./vim ~/.vim
```

`-L` matters: the folder has symbolic links to [vim-common](../vim-common/). Or link it: `ln -s "$PWD/vim" ~/.vim`.

Then run `:IdeInstall` in Vim and restart it. It downloads the plugins at the commits listed in `ide/plugins.vim`. Nothing is downloaded without this command.

## Tools

If you also use the [Neovim configuration](../nvim/), run `:IdeTools` there: Vim finds the tools in `~/.local/share/nvim/mason/bin`. This is the simplest way, because jdtls, groovy-language-server and helm-ls have no Debian package.

Without Neovim put the programs you need into `PATH`. For example these cover YAML, Bash, Ansible, Docker, JSON and Python:

```bash
npm install --global --prefix ~/.local bash-language-server@5.8.1 yaml-language-server@2.0.0 @ansible/ansible-language-server@26.6.0 dockerfile-language-server-nodejs@0.15.0 vscode-langservers-extracted@4.10.0
pipx install basedpyright==1.40.3
pipx install ruff==0.17.8
pipx install ansible-lint==26.11.1
```

A missing program causes one message for a file type, not an error.

## Languages

The table of the [Neovim configuration](../nvim/README.md#languages) applies, with these differences:

- CloudFormation is checked by yaml-language-server only, not by cfn-lint.
- For JSON only `package.json`, `tsconfig.json` and Renovate files have a schema.
- `<Space>cf` runs only the formatter of ruff, not the sorting of imports.

`terraform fmt`, `terragrunt hcl fmt` and `packer fmt` also run on save, except for files with secrets.

## Keys

The leader key is Space.

| Key | Action |
|---|---|
| `Space f` + `f` `g` `b` `r` `s` `k` `h` | find files, text, buffers, recent files, symbols, keys, help |
| `Space e` | file tree: `l` opens, `h` closes a directory, Enter opens a file |
| `gd`, `grr`, `gri`, `K` | definition, references, implementation, documentation |
| `Space c` + `a` `r` `f` `h` `o` | code action, rename, format, inlay hints, organize imports |
| `]d` `[d`, `Space x` + `x` `b` `d` | next and previous error; quickfix list, location list, full message |
| `]c` `[c`, `Space g` + `p` `s` `r` | next and previous Git change; preview, stage, reset |
| `Space g` + `b` `d` `l` | blame, diff, commits |
| `Space t t`, `Esc Esc` | show or hide the terminal, leave its insert mode |
| `Tab` `Shift-Tab` | choose a completion |
| `Ctrl-j`, `Ctrl-l` `Ctrl-h` | expand a snippet, jump to its next and previous field |
| `Space y`, `Space p` | copy to and paste from the system clipboard |
| `Space w`, `Space q`, `Ctrl-h/j/k/l` | write, close, move between windows |

## Plugins

| Plugin | Why |
|---|---|
| yegappan/lsp | language server client and completion, written in Vim9 script, needs no Node.js or Python |
| ale | linters, formatters and one list for all errors |
| fzf, fzf.vim | finder |
| vim-fern | file tree |
| vim-fugitive, vim-gitgutter | Git commands, signs, staging |
| vim-vsnip, vim-vsnip-integ | snippets, also those of the language servers |
| vim-helm | highlighting of Helm templates |

They are plain Vim packages, so there is no plugin manager. To update one, change its commit in `ide/plugins.vim`, run `:IdeInstall` and restart Vim.

To add a language server, add an entry to `s:servers` in `ide/lsp.vim`.

## Remove

```bash
rm -rf ~/.vim ~/.local/share/kubenoir-vim
```

If you installed with a link, use `rm ~/.vim` for the first one. If you moved a configuration away, move it back.

## Security and privacy

The [section of the Neovim configuration](../nvim/README.md#security-and-privacy) applies here too, including `KUBENOIR_SAFE=1 vim` for projects you do not trust. Differences:

- ALE and vim-gitgutter pass text to programs in temporary files, so both are off for files with secrets. These show no errors and no Git signs, and only a language server can format them.
- Without `--offline`, which ALE cannot set, ansible-lint can download the roles and collections of a `requirements.yml`.
- yaml-language-server downloads the catalogue of schemastore.org itself.

## Limits

- A Java project is indexed per directory in which Vim was started, so start Vim in the root of the project.
- `Space f g` without `ripgrep` asks for the text first and searches with `git grep`.
