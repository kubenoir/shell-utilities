# kubenoir: themes for command-line tools

The design of the [Vim and Neovim colour scheme](../vim-common/) for k9s, lazygit, fzf, bat, git and delta. The folders are independent. Nothing here replaces a configuration file: each theme is a separate file that your own configuration refers to.

![A list of pods in k9s, coloured by status](../docs/images/k9s.png)

You need a terminal with true colour. Run the commands in this folder.

| Folder | Tested with |
|---|---|
| `k9s` | k9s 0.60.0 |
| `lazygit` | lazygit 0.69.0 |
| `fzf` | fzf 0.44.1 and 0.74.5 |
| `bat` | bat 0.26.1 |
| `git` | git 2.53.0, delta 0.25.0 |

## k9s

```bash
mkdir -p ~/.config/k9s/skins
```

```bash
cp ./k9s/kubenoir.yaml ~/.config/k9s/skins/
```

Then set the skin in `~/.config/k9s/config.yaml`; add only the lines that are missing:

```yaml
k9s:
  ui:
    skin: kubenoir
```

`k9s info` prints the folders in use. To try it once, start k9s with `K9S_SKIN=kubenoir k9s`.

## lazygit

```bash
mkdir -p ~/.config/lazygit
```

```bash
cp ./lazygit/kubenoir.yml ~/.config/lazygit/
```

lazygit can merge several files; later ones win. Add this to `~/.bashrc` or `~/.zshrc`. Without a `config.yml` lazygit would not start, so leave out the first path and the comma in that case:

```bash
export LG_CONFIG_FILE="$HOME/.config/lazygit/config.yml,$HOME/.config/lazygit/kubenoir.yml"
```

## fzf

```bash
mkdir -p ~/.config/fzf
```

```bash
cp ./fzf/kubenoir.sh ~/.config/fzf/
```

Add this to `~/.bashrc` or `~/.zshrc`, after your own `FZF_DEFAULT_OPTS`; the colours are appended to it:

```bash
source ~/.config/fzf/kubenoir.sh
```

## bat

On Debian, Ubuntu and Kali the command is called `batcat`; write that instead of `bat`.

```bash
mkdir -p "$(bat --config-dir)/themes"
```

```bash
cp ./bat/kubenoir.tmTheme "$(bat --config-dir)/themes/"
```

```bash
bat cache --build
```

Add this to `~/.bashrc` or `~/.zshrc`:

```bash
export BAT_THEME=kubenoir
```

## git

Colours for `diff`, `status`, `branch`, `log` and `grep`:

```bash
mkdir -p ~/.config/git
```

```bash
cp ./git/kubenoir.gitconfig ~/.config/git/
```

```bash
git config --global --add include.path ~/.config/git/kubenoir.gitconfig
```

### delta (optional)

Only if [delta](https://github.com/dandavison/delta) is installed. Install the bat theme first, because delta takes the syntax colours from it.

```bash
cp ./git/delta.gitconfig ~/.config/git/kubenoir-delta.gitconfig
```

```bash
git config --global --add include.path ~/.config/git/kubenoir-delta.gitconfig
```

Try it on one diff:

```bash
git diff | delta --features=kubenoir
```

Use it always; this replaces your current pager and delta features:

```bash
git config --global core.pager delta
```

```bash
git config --global delta.features kubenoir
```

lazygit can use it too, with this in its `config.yml`:

```yaml
git:
  diffRenderers:
    - command: delta --features=kubenoir --paging=never
```

## Remove

Delete the lines you added to your configuration, then the files. For git:

```bash
git config --global --unset-all --fixed-value include.path ~/.config/git/kubenoir.gitconfig
```

```bash
git config --global --unset-all --fixed-value include.path ~/.config/git/kubenoir-delta.gitconfig
```

If you turned delta on, also remove `core.pager` and `delta.features`. After deleting the bat theme, run `bat cache --build` again.

## Limits

- **k9s:** the selected row takes the colour of the status of the resource, and `n/a` keeps a colour of k9s.
- **lazygit:** many texts use the ANSI colours of the terminal, so it looks complete only with the [Konsole scheme](../konsole/) or a similar one. The built-in diff view has fixed background colours; use delta to change them.
- **bat:** the marks of changed lines use the ANSI colours of the terminal.
- **git:** the background of a changed line ends with its text; delta fills the whole line.
