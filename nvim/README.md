# kubenoir: Neovim as an IDE for DevOps work

A Neovim configuration for Terraform, Terragrunt, Ansible, Kubernetes, Helm, CI pipelines, Docker, Java, Groovy, Python and Bash, with the `kubenoir` colour scheme. The [Vim version](../vim/) is a lighter one with the same keys.

![A Terraform file in Neovim with a warning and an error at the end of the lines](../docs/images/neovim-terraform.png)

A beginner-friendly guide to installation and the basic commands, in Hungarian: [VIM-NVIM.md](../VIM-NVIM.md).

## Prerequisites

- Neovim 0.12 or newer. Tested with 0.12.6 on Kali Linux.
- `git`, `curl`, `tar`, `unzip` and a C compiler.
- `npm` for the YAML, Bash, Ansible, Docker and JSON language servers.
- Java 21 or newer for Java and Groovy; `python3` with `venv` for the Python tools.
- `terraform`, `terragrunt`, `packer`, `helm` and `ansible` if you work with them. They are not installed by this configuration.
- A font with Powerline symbols, for example Hack or Fira Code. A Nerd Font is optional, see [Settings](#settings).
- Recommended: `ripgrep`. Without it the text search uses `git grep`.
- About 1.5 GB of disk space for all the tools.

On Debian or Kali:

```bash
sudo apt install neovim git curl unzip build-essential npm ripgrep python3-venv
```

## Try it without touching your configuration

```bash
cp -rL ./nvim ~/.config/kubenoir-nvim
NVIM_APPNAME=kubenoir-nvim nvim
```

Run these from the root of the repository. `-L` matters: the folder has symbolic links to [vim-common](../vim-common/). Everything stays in directories named `kubenoir-nvim`.

## Install

Move an existing configuration away first, then copy:

```bash
mv ~/.config/nvim ~/.config/nvim.bak
cp -rL ./nvim ~/.config/nvim
```

Or link it, so that `git pull` updates it: `ln -s "$PWD/nvim" ~/.config/nvim`.

Then two commands inside Neovim, with a restart after each. Nothing is downloaded without them:

1. `:IdeInstall` installs the plugins at the commits of `nvim-pack-lock.json`.
2. `:IdeTools` installs the language servers, linters, formatters and syntax parsers. It took about a minute on a fast connection. `:Mason` shows the progress.

`:checkhealth ide` lists what is missing for which file type.

## Languages

| Files | Completion and errors | Extra linter | Formatter |
|---|---|---|---|
| Terraform (`*.tf`, `*.tfvars`) | terraform-ls | tflint | `terraform fmt` * |
| Terragrunt and other HCL | terragrunt-ls | | `terragrunt hcl fmt` * |
| Packer (`*.pkr.hcl`) | highlighting only | | `packer fmt` * |
| Ansible playbooks and roles | ansible-language-server | ansible-lint | |
| Kubernetes manifests, also well-known custom resources | yaml-language-server | | yaml-language-server |
| CloudFormation (YAML) | yaml-language-server | cfn-lint | yaml-language-server |
| GitLab CI, Compose, other YAML | yaml-language-server | | yaml-language-server |
| GitHub Actions | yaml-language-server | actionlint | yaml-language-server |
| Helm templates | helm-ls | | |
| Dockerfile | dockerfile-language-server | hadolint | dockerfile-language-server |
| Java | jdtls | | google-java-format |
| Groovy, Jenkinsfile, Gradle | groovy-language-server | | |
| Python | basedpyright, ruff | | ruff |
| Bash | bash-language-server | shellcheck | shfmt |
| JSON, TOML | vscode-json-language-server, tombi | | the same |
| Markdown | marksman, rumdl | | rumdl |
| Vagrantfile | Ruby highlighting only | | |

`*` also runs on save, except for files with secrets. Everything else is formatted only with `<Space>cf`, so that a small change does not reformat a whole shared file. The list is `on_save` in `lua/ide/format.lua`.

A YAML file counts as a Kubernetes manifest if it has `apiVersion` and `kind`, and as CloudFormation if it has `AWSTemplateFormatVersion`. A playbook is recognised by its directory (`playbooks`, `roles`, `group_vars`, `host_vars`) or by a `hosts:` line.

## Keys

The leader key is Space. Wait a moment after pressing it and the possible keys are shown.

| Key | Action |
|---|---|
| `Space f` + `f` `g` `b` `r` `s` `d` `k` `h` | find files, text, buffers, recent files, symbols, diagnostics, keys, help |
| `Space e` | file explorer in columns: `l` in, `h` out, `=` writes changes, `q` closes |
| `gd`, `grr`, `gri`, `K` | definition, references, implementation, documentation |
| `Space c` + `a` `r` `f` `h` | code action, rename, format, inlay hints |
| `Space c` + `o` `v` | Java: organize imports, extract variable |
| `]d` `[d`, `Space x` + `x` `b` `d` | next and previous error; list of the project, list of the file, error of the line |
| `]c` `[c`, `Space g` + `p` `s` `r` | next and previous Git change; preview, stage, reset |
| `Space g` + `b` `B` `d` `l` `h` | blame line, blame file, diff, commits, changes |
| `Space d` + `b` `c` `i` `o` `O` `q` | breakpoint, start or continue, step into, over, out, stop |
| `Space d` + `t` `T` | run the test at the cursor, the tests of the class (Java, Python) |
| `Space t t`, `Esc Esc` | show or hide the terminal, leave its insert mode |
| `Tab` `Shift-Tab`, `Ctrl-Space` | choose a completion, ask for one |
| `Ctrl-j`, `Ctrl-l` `Ctrl-h` | expand a snippet, jump to its next and previous field |
| `Space y`, `Space p` | copy to and paste from the system clipboard |
| `Space w`, `Space q`, `Ctrl-h/j/k/l` | write, close, move between windows |

Snippets: `var` `out` `mod` `tf` (Terraform), `tg` `dep` (Terragrunt), `play` `task` `block` (Ansible), `deploy` `svc` (Kubernetes), `pipeline` `stage` (Jenkins), `job` (GitLab, GitHub), `strict` `usage` (Bash), `main` (Python), `multi` (Dockerfile).

## Plugins

| Plugin | Why |
|---|---|
| nvim-lspconfig | start commands of the language servers |
| mason.nvim | installs the tools at fixed versions |
| nvim-treesitter | syntax parsers |
| mini.nvim | finder, explorer, completion, snippets, key hints, pairs: one plugin instead of seven |
| gitsigns.nvim | Git signs, blame, staging, diff |
| conform.nvim, nvim-lint | formatters and linters that are not language servers |
| SchemaStore.nvim | catalogue of the JSON and YAML schemas |
| nvim-jdtls | Java refactoring and tests |
| nvim-dap, nvim-dap-python, nvim-dap-view | debugger |

The plugin manager is `vim.pack`, which is part of Neovim, so nothing has to be downloaded to start. Neovim still calls it experimental.

## Settings

Set these in `lua/ide/options.lua`:

- `vim.g.kubenoir_nerd_font = 1` shows file icons instead of letters. It needs a Nerd Font.
- `vim.g.kubenoir_powerline = 0` removes the Powerline symbols from the status line.

To add a language: add the server to `servers` and `programs` in `lua/ide/lsp.lua`, its package to `M.packages` and its parser to `M.parsers` in `lua/ide/tools.lua`, then run `:IdeTools`.

The Kubernetes version of the schemas is `kubernetes_version` in `lua/ide/lsp.lua`.

## Update

- **Plugins:** `:IdeUpdate` shows the changes, `:write` accepts them. It changes `nvim-pack-lock.json`. After an update of nvim-treesitter run `:TSUpdate`.
- **Tools:** change the versions and the date of the registry in `lua/ide/tools.lua`, then run `:IdeTools`. jdtls also has its own file, `lua/ide/registry/jdtls.lua`.

## Remove

```bash
rm -rf ~/.config/nvim ~/.local/share/nvim ~/.local/state/nvim ~/.cache/nvim
```

This deletes the undo history of Neovim too. If you moved a configuration away, move it back. For the trial use the same command with `kubenoir-nvim` in place of `nvim`.

## Security and privacy

- **Untrusted projects:** language servers and linters can run code of the project they open. For example jdtls runs Gradle build scripts, tflint loads plugins and Ansible reads `ansible.cfg`. Open a project you do not trust with `KUBENOIR_SAFE=1 nvim`, which starts none of them.
- **Files with secrets** such as `*.tfvars`, `*.tfstate`, `.env`, `*.pem`, Vault files, `~/.aws` and `~/.kube/config` get no swap, undo or backup file and no format on save. The list is in `vim-common/autoload/kubenoir/secrets.vim` and works by file name, so check that it covers your files. Encrypted Ansible Vault files are recognised by their first line.
- Yanked text is not saved between sessions, and the log of the language servers is off, because some of them write file contents into it. To debug a server run `:lua vim.lsp.log.set_level('debug')`.
- Modelines and project configuration files (`.nvim.lua`, `.exrc`) are not read.
- No key runs `terraform apply`, `kubectl` or `aws`. There is no AI plugin and no telemetry.

Network use:

| When | Where |
|---|---|
| `:IdeInstall`, `:IdeUpdate` | github.com |
| `:IdeTools` | github.com, npm, PyPI, Maven and Gradle servers, download.eclipse.org, projectlombok.org, releases.hashicorp.com, open-vsx.org |
| opening YAML, JSON or TOML | schemas from schemastore.org, raw.githubusercontent.com, gitlab.com and the other addresses of the SchemaStore catalogue |
| opening Java or Gradle projects | the dependencies of the project, and its Gradle version |

The versions of the tools are fixed, but most downloads are not checked against a checksum.

## Limits

- Tested on x86-64 Linux only.
- terragrunt-ls is an early version (0.0.6): it completes blocks and finds syntax errors, but does not report an unknown `local`.
- In a Jenkinsfile only syntax errors are found; the pipeline steps are not known to the server.
- Groovy, Ansible and Helm files have no formatter.
- Debugging Python tests uses unittest, or pytest if the project has a `pytest.ini` or a `[tool.pytest…]` section.
- The first opening of a Java project takes several seconds, until jdtls has indexed it.
