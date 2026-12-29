# shell-utilities

Kisebb, egymástól független shell-segédeszközök gyűjteménye: VPN-segédszkript, Linux virtuális gép Androidon, színes prompt bash-hez és zsh-hoz, DevOps-munkára beállított Vim és Neovim, tmux-beállítás, valamint egységes sötét téma a Midnight Commanderhez, a Konsole-hoz és több parancssori eszközhöz.

![tmux három panellel; az állapotsor a Git-ágat és pirossal az éles Kubernetes-környezetet mutatja](docs/images/tmux.png)

![zsh-prompt: az AWS-profil, a Terraform-workspace és a Git-ág mellett pirossal jelenik meg az éles Kubernetes-környezet](docs/images/prompt-zsh.png)

## Tartalom

| Mappa | Mire való? |
|---|---|
| [csd-wrapper](csd-wrapper/) | Segédszkript az OpenConnecthez olyan Cisco AnyConnect VPN-ekhez, amelyek CSD (hostscan) ellenőrzést kérnek |
| [konsole](konsole/) | A KDE Konsole színei: külön séma a terminálhoz és az ablak keretéhez |
| [linux-on-android](linux-on-android/) | Alpine Linux telepítése QEMU virtuális gépbe Androidon, a Termux alkalmazásban, benne igény szerint Dockerrel |
| [mc-skin](mc-skin/) | Sötét Midnight Commander-téma a [www.bereslaszlo.hu](https://www.bereslaszlo.hu) színeivel, true color és 256 színű változatban |
| [nvim](nvim/) | Neovim fejlesztőkörnyezetként DevOps-munkához: kiegészítés, hibajelzés, formázás, Git, hibakeresés, a `kubenoir` színtémával |
| [prompt-bash](prompt-bash/) | Powerline stílusú bash-prompt, külön változatban a saját és a root felhasználónak; korábbi neve `powershell-for-bash` |
| [prompt-zsh](prompt-zsh/) | Ugyanez a prompt zsh-hoz; egyetlen fájl, amely magától felismeri a rootot; korábbi neve `powershell-for-zsh` |
| [themes](themes/) | Ugyanez a színvilág a k9s, a lazygit, az fzf, a bat és a `git diff` számára, igény szerint a deltához is |
| [tmux](tmux/) | tmux-beállítás bővítmények nélkül; az állapotsor a Git-ágat és a Kubernetes-környezetet mutatja, az éleset pirossal |
| [vim](vim/) | Ugyanez Vimhez, könnyebb változatban, azonos billentyűkkel |
| [vim-common](vim-common/) | A két szerkesztő közös fájljai: a `kubenoir` színtéma, az állapotsor, a fájltípusok és a kódrészletek; a színtéma önállóan is telepíthető |

## Használat

| Mappa | Mi kell hozzá? | Lépések |
|---|---|---|
| `csd-wrapper` | Linux, bash, OpenConnect, `curl`, `gunzip` | [README](csd-wrapper/README.md) |
| `konsole` | KDE Plasma és Konsole | [README](konsole/README.md) |
| `linux-on-android` | 64 bites Android, Termux, internetkapcsolat; a virtuális gép alapesetben 1 GB memóriát és legfeljebb 8 GB tárhelyet használ | [README](linux-on-android/README.md) |
| `mc-skin` | Midnight Commander, 256 színű vagy true color terminál | [README](mc-skin/README.md) |
| `nvim` | Neovim 0.12 vagy újabb, Git, C-fordító, npm, Java 21 vagy újabb, kb. 1,5 GB tárhely | [Telepítés és alapparancsok](VIM-NVIM.md), [README](nvim/README.md) |
| `prompt-bash` | bash, Git a `__git_ps1` függvénnyel, Powerline-jeleket tartalmazó betűkészlet | [README](prompt-bash/README.md) |
| `prompt-zsh` | zsh, Git, Powerline-jeleket tartalmazó betűkészlet | [README](prompt-zsh/README.md) |
| `themes` | true color terminál és az az eszköz, amelyikhez a téma készült | [README](themes/README.md) |
| `tmux` | tmux 3.4 vagy újabb, bash, Git, true color terminál, Powerline-jeleket tartalmazó betűkészlet | [README](tmux/README.md) |
| `vim` | Vim 9.1 vagy újabb, Git, `fzf`; a nyelvi eszközök közösek a Neovimmel | [Telepítés és alapparancsok](VIM-NVIM.md), [README](vim/README.md) |
| `vim-common` | Vim 9 vagy Neovim, 256 színű vagy true color terminál | [README](vim-common/README.md) |

Mindkét prompt az időt, a gép nevét, az aktív AWS-profilt, Kubernetes-környezetet és Terraform-workspace-t (az éles pirossal), az aktuális mappát, a futó háttérfolyamatok számát, a Git-ág állapotát és a hibás parancs kilépési kódját mutatja.

## Képernyőképek

| | |
|---|---|
| ![Neovim: Terraform-fájl a sorok végén megjelenő figyelmeztetéssel és hibával](docs/images/neovim-terraform.png)<br>[Neovim](nvim/) | ![Vim: fájlböngésző és egy Kubernetes-leíró két megjelölt hibával](docs/images/vim-kubernetes.png)<br>[Vim](vim/) |
| ![Midnight Commander két panellel, kijelölt fájlokkal](docs/images/midnight-commander.png)<br>[Midnight Commander](mc-skin/) | ![Konsole-ablak sötét kerettel és a terminál színeinek táblázatával](docs/images/konsole.png)<br>[Konsole](konsole/) |
| ![k9s: podok listája, az állapotuk szerint színezve](docs/images/k9s.png)<br>[k9s](themes/README.md#k9s) | ![git diff a deltával: zöld és piros hátterű sorok, kiemelt eltérésekkel](docs/images/git-delta.png)<br>[git diff a deltával](themes/README.md#git) |

A képeken csak bemutatóadatok láthatók.

## Korlátok és biztonság

- **csd-wrapper:** a szkript a VPN-szerverről letöltött programot (`cstub`) futtat a gépeden, és a letöltött fájlokat nem ellenőrzi újra az ellenőrzőösszegük alapján. Csak megbízható szerverhez használd, lehetőleg korlátozott jogú felhasználóval (`--csd-user`).
- **konsole:** a terminál és az ablakkeret színe két külön beállítás, mindkettőt ki kell választani. A keret színe csak a Konsole-ra vonatkozik, a többi programra nem. Waylanden nincs tesztelve.
- **linux-on-android:** a telefonon a QEMU szoftveresen emulálja az x86_64-es processzort, ezért a virtuális gép lassú.
- **linux-on-android:** az SSH-port csak a `127.0.0.1` címen érhető el, és SSH-n a `root` csak kulccsal léphet be. A telepítő az üres `root` jelszót is elfogadja, ezért adj meg erős jelszót. A kulcson nincs jelszó, ezért a virtuális gép mappáját ne tedd megosztott tárhelyre.
- **mc-skin:** a true color változathoz a `COLORTERM` változó értéke `truecolor` vagy `24bit` legyen, különben az mc hibát jelez, és az alapértelmezett témát tölti be. Világos változat nincs.
- **nvim, vim:** a nyelvi szerverek és az ellenőrzők a megnyitott projekt kódját is futtathatják (például a Gradle build szkriptjeit). Nem megbízható projektet a `KUBENOIR_SAFE=1` környezeti változóval nyiss meg.
- **nvim, vim:** a titkokat tartalmazó fájlokról (például `*.tfvars`, `.env`, `*.pem`) nem készül swap-, undo- és biztonsági másolat. A felismerés a fájlnév alapján történik, ezért ellenőrizd, hogy a listában a te fájljaid is benne vannak-e.
- **nvim, vim:** bővítményt és eszközt csak külön parancsra töltenek le (`:IdeInstall`, `:IdeTools`). A YAML- és JSON-sémák viszont a fájl megnyitásakor, automatikusan töltődnek le az internetről.
- **prompt-bash, prompt-zsh:** a színek és az elrendezés a fájlokba vannak írva. A környezetjelzők ki- és bekapcsolhatók, és az éles környezetet jelentő szavak is megadhatók a `KUBENOIR_PROMPT_*` változókkal, lásd a [bash](prompt-bash/README.md#environment-indicators)- és a [zsh](prompt-zsh/README.md#environment-indicators)-változat leírását. A Linux szöveges konzolján (`TERM=linux`) a prompt nem kapcsol be.
- **prompt-bash, prompt-zsh:** az éles környezet piros jelzése csak a név alapján működő vizuális segítség, nem védelem: egyetlen parancsot sem állít meg, és a más nevű éles környezetet nem ismeri fel. A parancssorban megadott `--profile` és `--context` sem látszik benne.
- **prompt-bash, prompt-zsh:** a prompt nem futtatja azokat a programokat, amelyeket egy idegen Git-repó a saját beállításaiban megad. Ha emiatt nem tudja biztonságosan megszámolni a módosított fájlokat, szám helyett `?` jelenik meg; ez a `KUBENOIR_PROMPT_GIT_STATE` változóval állítható, lásd a [bash](prompt-bash/README.md#git-and-repositories-of-others)- és a [zsh](prompt-zsh/README.md#git-and-repositories-of-others)-változat leírását. A kézzel kiadott `git status` ellen ez nem véd.

- **themes:** a lazygit és a bat részben a terminál alapszíneit használja, ezért teljesen csak a [konsole](konsole/) sémájával egységes.
- **tmux:** az éles környezet piros jelzése csak emlékeztető, nem védelem, és a `kubectl --context` kapcsolót nem látja. Ha a `KUBECONFIG` változót egy panelen belül módosítod, a `pane-kubeconfig.sh` fájlt is be kell tölteni, különben az állapotsor más környezetet mutathat.
- **tmux:** az állapotsor szkriptje a kubeconfig fájlból csak a `current-context` sort olvassa ki, és soha nem kapcsolódik a klaszterhez.

## Automatikus ellenőrzés

A [GitHub Actions](.github/workflows/ci.yml) minden pull requestnél, valamint a `main` és a `develop` ág minden feltöltésekor lefut:

| Mit ellenőriz? | Helyi futtatás |
|---|---|
| A szkriptek hibái (`shellcheck`, `zsh -n`), a JSON-, YAML- és Python-fájlok szintaxisa, a workflow (`actionlint`), a Markdown-fájlok relatív linkjei és horgonyai (`lychee`) | `tests/lint.sh` |
| A két prompt működése, rosszindulatú nevekkel is | `tests/prompt.sh` |
| A tmux állapotsora, a témák szintaxisa, színei és kontrasztja | `tests/themes.sh` |
| A Vim és a Neovim hiba nélkül elindul, a színtéma betöltődik, minden `.vim` és `.lua` fájl értelmezhető; a `--plugins` kapcsolóval a bővítmények telepítése is | `tests/editors.sh` |
| Nem került-e titok a Git-előzményekbe | `gitleaks git --redact .` |

A külső linkeket hetente egyszer, külön ellenőrzi, így egy másik oldal kimaradása nem akasztja meg a pull requesteket.

A helyi futtatás egyik teszttel sem nyúl a saját beállításaidhoz. A szükséges programok a szkriptek elején olvashatók; a `tests/themes.sh` a hiányzó eszközök ellenőrzését kihagyja, és ezt ki is írja. A CI-ban használt eszközverziók x86_64-es Linuxra, ellenőrzőösszeggel ellenőrizve letölthetők:

```bash
.github/install_tools.sh ~/.cache/shell-utilities-tools shellcheck actionlint lychee gitleaks
```

```bash
PATH="$HOME/.cache/shell-utilities-tools:$PATH" tests/lint.sh
```

## Licenc

A repó [MIT-licencű](LICENSE), a következő kivétellel:

- **csd-wrapper:** a [wrapper.sh](csd-wrapper/wrapper.sh) az OpenConnect 8.20-as verziójában található [csd-wrapper.sh](https://gitlab.com/openconnect/openconnect/-/blob/v8.20/trojans/csd-wrapper.sh) módosított változata, a licence [LGPL 2.1](csd-wrapper/LICENSE).
