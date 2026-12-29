# kubenoir: tmux configuration

A small tmux configuration and a dark theme in the design of the [Vim and Neovim colour scheme](../vim-common/). The status line shows the session, the windows, the Git branch of the active pane, the Kubernetes context (**red, with an exclamation mark, for production**) and the time. No plugins, no downloads.

![tmux with three panes; the status line shows the Git branch and a production Kubernetes context in red](../docs/images/tmux.png)

| File | Purpose |
|---|---|
| `tmux.conf` | true colour, mouse, 50,000 lines of history, vi keys in copy mode, windows from 1, no delay after `Escape`; loads the theme |
| `kubenoir.conf` | the theme and the status line; also works with your own `tmux.conf` |
| `kubenoir-status.sh` | prints the Git branch and the Kubernetes context |
| `pane-kubeconfig.sh` | optional: reports the `KUBECONFIG` of each pane, for bash and zsh |

## Prerequisites

- tmux 3.4 or newer. Tested with 3.4 and 3.8a; check yours with `tmux -V`.
- bash and Git. `kubectl` is not needed.
- A terminal with true colour and a font with Powerline symbols.

## Install for your user

This keeps the files in `~/.config/tmux`. If you already have a `~/.tmux.conf` or `~/.config/tmux/tmux.conf`, use the next section instead.

```bash
mkdir -p ~/.config/tmux
```

```bash
cp --no-clobber ./tmux.conf ~/.config/tmux/
```

```bash
cp ./kubenoir.conf ./kubenoir-status.sh ./pane-kubeconfig.sh ~/.config/tmux/
```

New tmux servers read it by themselves. Load it into a running one:

```bash
tmux source-file ~/.config/tmux/tmux.conf
```

### With your own tmux.conf

```bash
mkdir -p ~/.config/tmux
```

```bash
cp ./kubenoir.conf ./kubenoir-status.sh ./pane-kubeconfig.sh ~/.config/tmux/
```

Then add this line to the end of your configuration:

```tmux
source-file ~/.config/tmux/kubenoir.conf
```

## Keys

The prefix is the default `Ctrl-b`; the session name turns amber while tmux waits for the next key.

| Key | Action |
|---|---|
| prefix, then `"` or `%` | split; the new pane stays in the current directory |
| prefix, then `[` | copy mode: `v` selects, `Ctrl-v` selects a block, `y` copies |
| prefix, then `z` | zoom the pane; the window gets a `+` |

With the mouse on, hold `Shift` to select text with the terminal instead of tmux.

## Kubernetes context

The script reads only the `current-context` line, by the rule of `kubectl`: `KUBECONFIG` can be a list, and the first file that sets the value wins; without `KUBECONFIG` it is `~/.kube/config`. If a file was chosen but gives no context, the status line shows `?`. It never contacts a cluster.

A context counts as production if a part of its name is `prod`, `production`, `prd` or `live`, also with a number (`prod2`). `product`, `nonprod`, `preprod` and `acmeprod` do not count, nor does a word after `non`, `pre` or `not` (`non-prod`). The whole context is compared, also if only a part of it is shown. This is the rule of the prompts in this repository too. For other words, set the whole list before the line that loads the theme:

```tmux
set -g @kubenoir_production "prod production prd live main"
```

**tmux cannot see a `KUBECONFIG` that you set in a pane.** It only knows the environment in which the server or the session was started, so the status line could show another context than the one `kubectl` uses. If you change `KUBECONFIG` in your shells, add this to the end of `~/.bashrc` or `~/.zshrc`:

```bash
source ~/.config/tmux/pane-kubeconfig.sh
```

## Without Powerline symbols

Put this before the line that loads the theme:

```tmux
set -g @kubenoir_powerline 0
```

## Remove

Delete the `source-file` line from your own configuration, or the whole configuration if it came from here, and the line in `~/.bashrc` or `~/.zshrc`:

```bash
rm ~/.config/tmux/tmux.conf
```

```bash
rm ~/.config/tmux/kubenoir.conf ~/.config/tmux/kubenoir-status.sh ~/.config/tmux/pane-kubeconfig.sh
```

The colours disappear when the tmux server is restarted.

## Limits and safety

- The red colour is a reminder, not a protection. It does not see `kubectl --context`, and it follows changes within about five seconds.
- Only kubeconfig files in YAML are read, not in JSON.
- Branch and context names come from outside. In the status line everything except letters, digits and `. _ / @ : + = - * ?` becomes `_`, also accented letters, and long names lose their middle. For an EKS ARN only the name of the cluster is shown, and `***` stands for the 12 digits of an AWS account ID.
- Git is only asked for the branch, which starts no program of the repository, and it is stopped after one second if the `timeout` command exists (GNU coreutils; macOS does not have it by default).
- In terminals narrower than 80 columns the time is hidden.
- `xterm-256color` terminals are treated as true colour. If yours is not, delete the `terminal-features` line.
