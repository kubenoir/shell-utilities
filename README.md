# shell-utilities

Kisebb, egymástól független shell-segédeszközök gyűjteménye: VPN-segédszkript, Linux virtuális gép Androidon, színes prompt bash-hez és zsh-hoz, Midnight Commander-téma, valamint DevOps-munkára beállított Vim és Neovim.

## Tartalom

| Mappa | Mire való? |
|---|---|
| [csd-wrapper](csd-wrapper/) | Segédszkript az OpenConnecthez olyan Cisco AnyConnect VPN-ekhez, amelyek CSD (hostscan) ellenőrzést kérnek |
| [linux-on-android](linux-on-android/) | Alpine Linux telepítése QEMU virtuális gépbe Androidon, a Termux alkalmazásban, benne igény szerint Dockerrel |
| [mc-skin](mc-skin/) | Sötét Midnight Commander-téma a [www.bereslaszlo.hu](https://www.bereslaszlo.hu) színeivel, true color és 256 színű változatban |
| [nvim](nvim/) | Neovim fejlesztőkörnyezetként DevOps-munkához: kiegészítés, hibajelzés, formázás, Git, hibakeresés, a `kubenoir` színtémával |
| [prompt-bash](prompt-bash/) | Powerline stílusú bash-prompt, külön változatban a saját és a root felhasználónak; korábbi neve `powershell-for-bash` |
| [prompt-zsh](prompt-zsh/) | Ugyanez a prompt zsh-hoz; egyetlen fájl, amely magától felismeri a rootot; korábbi neve `powershell-for-zsh` |
| [vim](vim/) | Ugyanez Vimhez, könnyebb változatban, azonos billentyűkkel |
| [vim-common](vim-common/) | A két szerkesztő közös fájljai: a `kubenoir` színtéma, az állapotsor, a fájltípusok és a kódrészletek; a színtéma önállóan is telepíthető |

## Használat

| Mappa | Mi kell hozzá? | Lépések |
|---|---|---|
| `csd-wrapper` | Linux, bash, OpenConnect, `curl`, `gunzip` | [README](csd-wrapper/README.md) |
| `linux-on-android` | 64 bites Android, Termux, internetkapcsolat; a virtuális gép alapesetben 1 GB memóriát és legfeljebb 8 GB tárhelyet használ | [README](linux-on-android/README.md) |
| `mc-skin` | Midnight Commander, 256 színű vagy true color terminál | [README](mc-skin/README.md) |
| `nvim` | Neovim 0.12 vagy újabb, Git, C-fordító, npm, Java 21 vagy újabb, kb. 1,5 GB tárhely | [Telepítés és alapparancsok](VIM-NVIM.md), [README](nvim/README.md) |
| `prompt-bash` | bash, Git a `__git_ps1` függvénnyel, Powerline-jeleket tartalmazó betűkészlet | [README](prompt-bash/README.md) |
| `prompt-zsh` | zsh, Git, Powerline-jeleket tartalmazó betűkészlet | [README](prompt-zsh/README.md) |
| `vim` | Vim 9.1 vagy újabb, Git, `fzf`; a nyelvi eszközök közösek a Neovimmel | [Telepítés és alapparancsok](VIM-NVIM.md), [README](vim/README.md) |
| `vim-common` | Vim 9 vagy Neovim, 256 színű vagy true color terminál | [README](vim-common/README.md) |

Mindkét prompt az időt, a gép nevét, az aktív AWS-profilt, Kubernetes-környezetet és Terraform-workspace-t (az éles pirossal), az aktuális mappát, a futó háttérfolyamatok számát, a Git-ág állapotát és a hibás parancs kilépési kódját mutatja.

## Korlátok és biztonság

- **csd-wrapper:** a szkript a VPN-szerverről letöltött programot (`cstub`) futtat a gépeden, és a letöltött fájlokat nem ellenőrzi újra az ellenőrzőösszegük alapján. Csak megbízható szerverhez használd, lehetőleg korlátozott jogú felhasználóval (`--csd-user`).
- **linux-on-android:** a telefonon a QEMU szoftveresen emulálja az x86_64-es processzort, ezért a virtuális gép lassú.
- **linux-on-android:** az SSH-port csak a `127.0.0.1` címen érhető el, és SSH-n a `root` csak kulccsal léphet be. A telepítő az üres `root` jelszót is elfogadja, ezért adj meg erős jelszót. A kulcson nincs jelszó, ezért a virtuális gép mappáját ne tedd megosztott tárhelyre.
- **mc-skin:** a true color változathoz a `COLORTERM` változó értéke `truecolor` vagy `24bit` legyen, különben az mc hibát jelez, és az alapértelmezett témát tölti be. Világos változat nincs.
- **nvim, vim:** a nyelvi szerverek és az ellenőrzők a megnyitott projekt kódját is futtathatják (például a Gradle build szkriptjeit). Nem megbízható projektet a `KUBENOIR_SAFE=1` környezeti változóval nyiss meg.
- **nvim, vim:** a titkokat tartalmazó fájlokról (például `*.tfvars`, `.env`, `*.pem`) nem készül swap-, undo- és biztonsági másolat. A felismerés a fájlnév alapján történik, ezért ellenőrizd, hogy a listában a te fájljaid is benne vannak-e.
- **nvim, vim:** bővítményt és eszközt csak külön parancsra töltenek le (`:IdeInstall`, `:IdeTools`). A YAML- és JSON-sémák viszont a fájl megnyitásakor, automatikusan töltődnek le az internetről.
- **prompt-bash, prompt-zsh:** a színek és az elrendezés a fájlokba vannak írva. A környezetjelzők ki- és bekapcsolhatók, és az éles környezetet jelentő szavak is megadhatók a `KUBENOIR_PROMPT_*` változókkal, lásd a [bash](prompt-bash/README.md#environment-indicators)- és a [zsh](prompt-zsh/README.md#environment-indicators)-változat leírását. A Linux szöveges konzolján (`TERM=linux`) a prompt nem kapcsol be.
- **prompt-bash, prompt-zsh:** az éles környezet piros jelzése csak a név alapján működő vizuális segítség, nem védelem: egyetlen parancsot sem állít meg, és a más nevű éles környezetet nem ismeri fel. A parancssorban megadott `--profile` és `--context` sem látszik benne.

A repóban nincs CI, a szkripteket semmi sem ellenőrzi automatikusan. A két prompt tesztje kézzel futtatható: `tests/prompt.sh` (bash 4.4 vagy újabb, zsh és Git kell hozzá).

## Licenc

A repó [MIT-licencű](LICENSE), a következő kivétellel:

- **csd-wrapper:** a [wrapper.sh](csd-wrapper/wrapper.sh) az OpenConnect 8.20-as verziójában található [csd-wrapper.sh](https://gitlab.com/openconnect/openconnect/-/blob/v8.20/trojans/csd-wrapper.sh) módosított változata, a licence [LGPL 2.1](csd-wrapper/LICENSE).
