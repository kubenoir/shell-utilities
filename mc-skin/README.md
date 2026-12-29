# kubenoir: Midnight Commander skin

`kubenoir` is a dark skin for Midnight Commander with the colours of [www.bereslaszlo.hu](https://www.bereslaszlo.hu): teal for the cursor, titles and active elements, amber for marked files, hotkeys and search matches, red for errors.

![Midnight Commander with two panels, marked files in amber and the teal cursor](../docs/images/midnight-commander.png)

| File | Colours | Terminal |
|---|---|---|
| `kubenoir.ini` | the exact colours of the site | true colour, with `COLORTERM=truecolor` or `COLORTERM=24bit` |
| `kubenoir256.ini` | the nearest entries of the 256-colour palette | 256 colours, for example `TERM=xterm-256color` |

## Prerequisites

- Midnight Commander. Tested with 4.8.33 built with S-Lang; check yours with `mc --version`.
- A UTF-8 locale and a font with box-drawing characters.
- For `kubenoir.ini`, `echo $COLORTERM` must print `truecolor` or `24bit`. If it does not, mc shows an error and loads its default skin; use `kubenoir256.ini` instead.

## Install for your user

```bash
mkdir -p ~/.local/share/mc/skins
cp ./kubenoir.ini ./kubenoir256.ini ~/.local/share/mc/skins/
```

Try it without changing any setting:

```bash
mc -S kubenoir
```

`-S` applies only to that one mc process: `mcedit` and `mcview` started from its command line use the saved setting.

## Make it permanent

Use one of these:

- **Menu:** press `F9`, open Options > Appearance and choose the skin. Then select Options > Save setup.
- **Config file:** exit every running mc first, because mc can overwrite the file. Then set this in `~/.config/mc/ini`:

  ```ini
  [Midnight-Commander]
  skin=kubenoir
  ```

- **Environment variable:** `export MC_SKIN=kubenoir` in `~/.bashrc` or `~/.zshrc`. It takes precedence over the config file.

## Root user

`sudo` usually drops `COLORTERM`, so the 256-colour skin is the safe choice for root:

```bash
sudo mkdir -p /root/.local/share/mc/skins
sudo cp ./kubenoir256.ini /root/.local/share/mc/skins/
```

Then set `skin=kubenoir256` in root's `~/.config/mc/ini`, as above.

## Remove

Choose another skin in Options > Appearance and save the setup, remove `MC_SKIN` if you set it, then delete the files:

```bash
rm ~/.local/share/mc/skins/kubenoir.ini ~/.local/share/mc/skins/kubenoir256.ini
```

## Limits

- The colours of the syntax highlighting in the editor come from mc and from the palette of the terminal, not from the skin.
- mc 4.8.33 draws panel frames in the normal text colour, so they cannot have the darker border colour of the site.
- There is no light variant.
